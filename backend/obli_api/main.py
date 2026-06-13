from __future__ import annotations

import json
import mimetypes
import secrets
import uuid
from typing import Any
from urllib.parse import parse_qs, quote, urlparse

import httpx
from fastapi import FastAPI, File, Form, HTTPException, Request, Response, UploadFile
from fastapi.responses import HTMLResponse, RedirectResponse
from pydantic import BaseModel, Field

from . import procore_client, token_store
from .config import get_settings
from .procore_client import ProcoreError
from .supabase_store import SupabaseError, SupabaseStore


app = FastAPI(title="Obli API", version="0.1.0")

# Opaque Obli session tokens minted after a successful Procore connect. The
# backend holds the real Procore tokens server-side; the app only ever sees these.
_SESSION_TOKENS: set[str] = set()
_OAUTH_STATES: set[str] = set()
# States started from the iOS app, so the callback knows to bounce back to the
# `obli://` scheme with a session token instead of rendering the HTML table.
_OAUTH_APP_STATES: set[str] = set()


def _procore_detail(error: ProcoreError) -> dict[str, str]:
    return {"code": error.code, "message": error.message}


class ProjectContext(BaseModel):
    name: str = ""
    code: str = ""
    defaultRFIManager: str = ""


class ExtractionRequest(BaseModel):
    transcript: str
    projectName: str = ""
    projectCode: str = ""
    defaultRFIManager: str = ""
    project: ProjectContext | None = None


class ExtractedField(BaseModel):
    key: str
    label: str
    value: str
    source: str = "Obli"
    confidence: float = Field(ge=0, le=1)
    isRequired: bool = False


@app.get("/health")
async def health() -> dict[str, object]:
    settings = await _live_settings()
    return {
        "ok": True,
        "service": "obli-api",
        "runtime": "fastapi",
        "mode": "procore" if settings.procore_enabled else "mock",
        "procoreEnv": settings.procore_env,
        "procoreBaseURL": settings.procore_base_url,
        "openAIConfigured": settings.openai_configured,
        "procoreConfigured": settings.procore_configured,
        "procoreOAuthConfigured": settings.procore_oauth_configured,
        "supabaseDatastore": settings.supabase_enabled,
        "procoreConnected": settings.procore_has_token,
        "supabaseConfigured": settings.supabase_configured,
    }


@app.post("/api/transcriptions")
async def transcribe_audio(
    audio: UploadFile | None = File(default=None),
    file: UploadFile | None = File(default=None),
) -> dict[str, object]:
    settings = get_settings()
    if not settings.openai_configured:
        raise HTTPException(
            status_code=503,
            detail={
                "code": "openai_not_configured",
                "message": "OPENAI_API_KEY is required for real transcription.",
            },
        )

    upload = audio or file
    if upload is None:
        raise HTTPException(
            status_code=400,
            detail={
                "code": "missing_audio",
                "message": "Multipart upload must include an audio or file field.",
            },
        )

    audio_bytes = await upload.read()
    if not audio_bytes:
        raise HTTPException(
            status_code=400,
            detail={
                "code": "empty_audio",
                "message": "Audio upload was empty.",
            },
        )

    try:
        response = await _create_openai_transcription(settings.openai_api_key, settings.transcription_model, upload, audio_bytes)
    except httpx.HTTPStatusError as error:
        message = _openai_error_message(error.response)
        raise HTTPException(status_code=error.response.status_code, detail={"code": "openai_transcription_failed", "message": message}) from error
    except httpx.HTTPError as error:
        raise HTTPException(
            status_code=502,
            detail={
                "code": "openai_unreachable",
                "message": "Could not reach OpenAI transcription service.",
            },
        ) from error

    transcript = response.get("text") or response.get("transcript") or ""
    return {
        "transcript": transcript,
        "durationSeconds": response.get("duration") or response.get("durationSeconds") or 0,
    }


@app.post("/api/rfi/extract")
async def extract_rfi_fields(request: ExtractionRequest) -> dict[str, list[dict[str, object]]]:
    settings = get_settings()
    transcript = request.transcript.strip()
    if not transcript:
        return {"fields": []}
    if not settings.openai_configured:
        raise HTTPException(
            status_code=503,
            detail={
                "code": "openai_not_configured",
                "message": "OPENAI_API_KEY is required for RFI extraction.",
            },
        )

    try:
        fields = await _extract_fields_with_openai(settings.openai_api_key, settings.rfi_extraction_model, request)
    except httpx.HTTPStatusError as error:
        message = _openai_error_message(error.response)
        raise HTTPException(status_code=error.response.status_code, detail={"code": "openai_extraction_failed", "message": message}) from error
    except httpx.HTTPError as error:
        raise HTTPException(
            status_code=502,
            detail={
                "code": "openai_unreachable",
                "message": "Could not reach OpenAI extraction service.",
            },
        ) from error

    return {"fields": [field.model_dump() for field in fields]}


async def _create_openai_transcription(
    api_key: str,
    model: str,
    audio: UploadFile,
    audio_bytes: bytes,
) -> dict[str, object]:
    filename = audio.filename or "voice-note.m4a"
    content_type = audio.content_type or "application/octet-stream"
    # Bias the model toward construction/RFI vocabulary and English, which makes
    # short jobsite clips (incl. appended takes) transcribe far more reliably.
    async with httpx.AsyncClient(timeout=120) as client:
        response = await client.post(
            "https://api.openai.com/v1/audio/transcriptions",
            headers={"Authorization": f"Bearer {api_key}"},
            data={
                "model": model,
                "language": "en",
                "prompt": (
                    "Construction jobsite voice note for a Procore RFI (request for information). "
                    "May mention room and grid numbers (e.g. A403, Grid C4), drawings, spec sections, "
                    "rebar, embed plates, sleeves, and a question for the design team."
                ),
            },
            files={"file": (filename, audio_bytes, content_type)},
        )
        response.raise_for_status()
        return response.json()


def _openai_error_message(response: httpx.Response) -> str:
    try:
        body = response.json()
    except ValueError:
        return response.text or f"OpenAI transcription failed with HTTP {response.status_code}."
    if isinstance(body, dict):
        error = body.get("error")
        if isinstance(error, dict) and error.get("message"):
            return str(error["message"])
        if body.get("message"):
            return str(body["message"])
    return f"OpenAI transcription failed with HTTP {response.status_code}."


async def _extract_fields_with_openai(api_key: str, model: str, request: ExtractionRequest) -> list[ExtractedField]:
    project = request.project or ProjectContext(
        name=request.projectName,
        code=request.projectCode,
        defaultRFIManager=request.defaultRFIManager,
    )
    prompt = (
        "Extract Procore RFI fields only when the transcript describes a construction issue needing clarification, direction, "
        "or a decision. If the transcript is casual speech, a test phrase, a reminder, or does not contain enough RFI detail, "
        "return an empty fields array. Required RFI fields are subject and question. Do not invent details. "
        f"Project: {project.name} ({project.code}). Default RFI manager: {project.defaultRFIManager}. "
        f"Transcript: {request.transcript}"
    )
    schema = {
        "type": "object",
        "additionalProperties": False,
        "properties": {
            "fields": {
                "type": "array",
                "items": {
                    "type": "object",
                    "additionalProperties": False,
                    "properties": {
                        "key": {"type": "string"},
                        "label": {"type": "string"},
                        "value": {"type": "string"},
                        "source": {"type": "string", "enum": ["From note", "Procore", "Email", "Obli", "Edited", "Required"]},
                        "confidence": {"type": "number"},
                        "isRequired": {"type": "boolean"},
                    },
                    "required": ["key", "label", "value", "source", "confidence", "isRequired"],
                },
            }
        },
        "required": ["fields"],
    }

    async with httpx.AsyncClient(timeout=120) as client:
        response = await client.post(
            "https://api.openai.com/v1/responses",
            headers={
                "Authorization": f"Bearer {api_key}",
                "Content-Type": "application/json",
            },
            json={
                "model": model,
                "input": [
                    {
                        "role": "system",
                        "content": "You return strict JSON for a field-first construction RFI assistant.",
                    },
                    {
                        "role": "user",
                        "content": prompt,
                    },
                ],
                "text": {
                    "format": {
                        "type": "json_schema",
                        "name": "rfi_extraction",
                        "schema": schema,
                        "strict": True,
                    }
                },
            },
        )
        response.raise_for_status()
        payload = response.json()

    text = _response_output_text(payload)
    if not text:
        return []
    parsed = json.loads(text)
    return [ExtractedField(**field) for field in parsed.get("fields", []) if field.get("value", "").strip()]


def _response_output_text(payload: dict[str, object]) -> str:
    if isinstance(payload.get("output_text"), str):
        return str(payload["output_text"])
    for item in payload.get("output", []) if isinstance(payload.get("output"), list) else []:
        if not isinstance(item, dict):
            continue
        for content in item.get("content", []) if isinstance(item.get("content"), list) else []:
            if isinstance(content, dict) and isinstance(content.get("text"), str):
                return str(content["text"])
    return ""


# --- Procore request models ----------------------------------------------


class RFISubmitBody(BaseModel):
    localID: str = ""
    idempotencyKey: str = ""
    subject: str = ""
    question: str = ""
    kind: str = "Question"
    dueDate: str | None = None
    rfiManager: str = ""
    rfiManagerProcoreID: str | None = None
    assignees: str = ""
    assigneeProcoreIDs: list[str] = Field(default_factory=list)
    responsibleContractor: str = ""
    specification: str = ""
    drawing: str = ""
    location: str = ""
    costCode: str = ""
    costImpact: str = ""
    scheduleImpact: str = ""
    isPrivate: bool = False
    reference: str = ""
    rfiStage: str = ""
    numberPrefix: str = ""
    projectID: str | None = None
    companyID: str | None = None
    attachmentLocalIDs: list[str] = Field(default_factory=list)
    acceptedAIContextRelatedRecordID: str | None = None
    loggedNote: str | None = None


class RFINoteBody(BaseModel):
    note: str = ""
    loggedNote: str = ""
    updateType: str = "field_note"


class OAuthCompleteBody(BaseModel):
    callbackURL: str = ""


# --- Procore response mapping ---------------------------------------------


def _map_project(raw: dict[str, Any], fallback_company_id: str) -> dict[str, Any]:
    company = raw.get("company") if isinstance(raw.get("company"), dict) else {}
    return {
        "id": str(raw.get("id") or ""),
        "companyID": str(company.get("id") or fallback_company_id or ""),
        "name": raw.get("name") or raw.get("display_name") or "Unnamed project",
        "code": str(raw.get("project_number") or raw.get("display_name") or raw.get("id") or ""),
    }


def _map_person(raw: dict[str, Any]) -> dict[str, Any]:
    name = raw.get("name") or " ".join(
        part for part in [raw.get("first_name"), raw.get("last_name")] if part
    ) or "Unnamed person"
    return {
        "id": str(raw.get("id") or ""),
        "name": name,
        "role": raw.get("job_title") or raw.get("title") or "",
    }


def _guess_content_type(filename: str) -> str:
    return mimetypes.guess_type(filename)[0] or "application/octet-stream"


def _content_disposition(filename: str) -> str:
    """HTTP headers are latin-1; Procore filenames can contain Unicode (e.g. a
    narrow no-break space). Provide an ASCII-safe `filename=` plus an RFC 5987
    `filename*` so the real name survives."""
    ascii_name = filename.encode("ascii", "replace").decode("ascii").replace('"', "'")
    quoted = quote(filename, safe="")
    return f"inline; filename=\"{ascii_name}\"; filename*=UTF-8''{quoted}"


def _entry_attachments(entry: dict[str, Any]) -> list[dict[str, Any]]:
    """The viewable files on a question/answer — id + filename + type only."""
    out: list[dict[str, Any]] = []
    for att in entry.get("attachments") or []:
        if not isinstance(att, dict):
            continue
        name = att.get("filename") or att.get("name") or "attachment"
        out.append({
            "id": str(att.get("id") or ""),
            "filename": name,
            "contentType": _guess_content_type(name),
            # Procore sets can_be_viewed once the file is processed/retrievable.
            "viewable": bool(att.get("can_be_viewed") or att.get("viewable")),
        })
    return out


def _find_attachment_url(rfi: dict[str, Any], attachment_id: str) -> tuple[str, str] | None:
    """Locate a thread attachment's signed URL + filename by id, scanning the
    RFI's own questions/answers (no arbitrary-URL proxying → no SSRF)."""
    def _scan(entry: dict[str, Any]) -> tuple[str, str] | None:
        for att in entry.get("attachments") or []:
            if isinstance(att, dict) and str(att.get("id")) == str(attachment_id):
                url = att.get("url")
                if url:
                    return url, (att.get("filename") or att.get("name") or "attachment")
        return None

    for question in rfi.get("questions") or []:
        if not isinstance(question, dict):
            continue
        if hit := _scan(question):
            return hit
        for answer in question.get("answers") or []:
            if isinstance(answer, dict) and (hit := _scan(answer)):
                return hit
    return None


def _map_status(rfi: dict[str, Any]) -> dict[str, Any]:
    ball = rfi.get("ball_in_court")
    if isinstance(ball, list):
        ball_name = ", ".join(p.get("name", "") for p in ball if isinstance(p, dict))
    elif isinstance(ball, dict):
        ball_name = ball.get("name", "")
    else:
        ball_name = ball or ""

    def _author(entry: dict[str, Any]) -> str:
        by = entry.get("created_by")
        return by.get("name", "") if isinstance(by, dict) else ""

    # Full conversation: the original question(s) followed by each reply. Each
    # entry carries its attachments (the PDFs/screenshots the office sends back),
    # but only id/filename/type — the signed URL stays server-side and is fetched
    # through the download proxy so the Procore token never reaches the device.
    thread: list[dict[str, Any]] = []
    answers: list[dict[str, Any]] = []
    for question in rfi.get("questions") or []:
        if not isinstance(question, dict):
            continue
        q_body = question.get("plain_text_body") or question.get("body")
        if q_body:
            thread.append({
                "id": str(question.get("id") or "question"),
                "author": _author(question),
                "body": q_body,
                "createdAt": question.get("created_at"),
                "isQuestion": True,
                "attachments": _entry_attachments(question),
            })
        for answer in question.get("answers") or []:
            if not isinstance(answer, dict):
                continue
            answers.append(answer)
            thread.append({
                "id": str(answer.get("id") or ""),
                "author": _author(answer),
                "body": answer.get("plain_text_body") or answer.get("body") or "",
                "createdAt": answer.get("created_at"),
                "isQuestion": False,
                "attachments": _entry_attachments(answer),
            })

    response_text = response_author = responded_at = None
    if answers:
        last = answers[-1]
        response_text = last.get("plain_text_body") or last.get("body")
        response_author = _author(last) or None
        responded_at = last.get("created_at")

    return {
        "data": {
            "status": rfi.get("status") or "open",
            "ball_in_court": ball_name,
            "response": response_text,
            "response_author": response_author,
            "responded_at": responded_at,
            "thread": thread,
        }
    }


async def _live_settings():
    """Settings whose Procore token reflects reality — hydrated from Supabase
    when the datastore is on (the token lives in `procore_connections`, not env)."""
    settings = get_settings()
    if token_store.use_supabase(settings):
        settings = await token_store.load_supabase_token(settings)
    return settings


async def _audit(settings, event_type: str, entity_type: str, entity_id: str | None = None, metadata: dict | None = None) -> None:
    """Best-effort operational trail in `audit_events` (no-op when Supabase off).
    Never logs token/transcript/URL material."""
    if not token_store.use_supabase(settings):
        return
    try:
        await SupabaseStore(settings).insert("audit_events", {
            "user_id": await token_store.owner_user_id(settings),
            "event_type": event_type,
            "entity_type": entity_type,
            "entity_id": entity_id,
            "metadata": metadata or {},
        })
    except SupabaseError:
        pass


async def _cache_projects(settings, mapped_projects: list[dict[str, Any]]) -> None:
    """Mirror the Procore project list into `procore_projects` (cross-device,
    offline-friendly). Best-effort; reads still come live from Procore."""
    if not token_store.use_supabase(settings) or not mapped_projects:
        return
    store = SupabaseStore(settings)
    for project in mapped_projects:
        try:
            await store.upsert("procore_projects", {
                "procore_company_id": str(project.get("companyID") or ""),
                "procore_project_id": str(project.get("id") or ""),
                "name": project.get("name") or "",
                "code": project.get("code") or "",
                "last_synced_at": _iso_now(),
            }, on_conflict="procore_company_id,procore_project_id")
        except SupabaseError:
            continue


def _iso_now() -> str:
    from datetime import datetime, timezone
    return datetime.now(timezone.utc).isoformat()


async def _fetch_me(settings) -> dict[str, Any]:
    try:
        return await procore_client._request(settings, "GET", "/rest/v1.0/me") or {}
    except ProcoreError:
        return {}


async def _session_payload(settings) -> dict[str, Any]:
    me = await _fetch_me(settings)
    company_id = settings.procore_company_id
    if not company_id:
        try:
            companies = await procore_client.list_companies(settings)
            if companies:
                company_id = str(companies[0].get("id") or "")
        except ProcoreError:
            company_id = ""
    token = secrets.token_urlsafe(24)
    _SESSION_TOKENS.add(token)
    return {
        "sessionToken": token,
        "expiresAt": None,
        "isProcoreConnected": settings.procore_has_token,
        "user": {
            "displayName": me.get("name") or "Procore user",
            "email": me.get("login") or me.get("email") or "unknown@procore.local",
            "procoreUserID": str(me.get("id")) if me.get("id") else None,
            "procoreCompanyID": company_id or None,
        },
    }


# --- Procore OAuth (browser-driven, redirect URI points at this backend) --


@app.get("/auth/procore/connect")
async def procore_connect():
    settings = get_settings()
    try:
        state = secrets.token_urlsafe(16)
        _OAUTH_STATES.add(state)
        return RedirectResponse(procore_client.build_authorize_url(settings, state))
    except ProcoreError as error:
        raise HTTPException(status_code=error.status_code, detail=_procore_detail(error)) from error


@app.get("/auth/procore/callback")
async def procore_callback(request: Request):
    code = request.query_params.get("code")
    state = request.query_params.get("state")
    error = request.query_params.get("error")
    is_app_flow = state in _OAUTH_APP_STATES
    _OAUTH_APP_STATES.discard(state)

    if error:
        if is_app_flow:
            return RedirectResponse(f"obli://auth/procore/callback?error={error}")
        return HTMLResponse(f"<h2>Procore authorization failed</h2><p>{error}</p>", status_code=400)
    if not code:
        return HTMLResponse("<h2>Missing authorization code</h2>", status_code=400)

    settings = get_settings()
    try:
        await procore_client.exchange_code(settings, code)
    except ProcoreError as exc:
        if is_app_flow:
            return RedirectResponse(f"obli://auth/procore/callback?error={exc.code}")
        return HTMLResponse(f"<h2>Token exchange failed</h2><pre>{exc.message}</pre>", status_code=exc.status_code)

    settings = await _live_settings()
    await _audit(settings, "oauth.completed", "procore_connection")

    # App-initiated connect: bounce back to the iOS custom scheme with a minted
    # session token so the app can finish sign-in (the data calls use the
    # server-side Procore token regardless).
    if is_app_flow:
        token = secrets.token_urlsafe(24)
        _SESSION_TOKENS.add(token)
        return RedirectResponse(f"obli://auth/procore/callback?sessionToken={token}&connected=1")

    rows = ""
    try:
        companies = await procore_client.list_companies(settings)
        if companies and not settings.procore_company_id:
            from .config import persist_env_values

            persist_env_values({"PROCORE_COMPANY_ID": str(companies[0].get("id"))})
            settings = get_settings()
        for company in companies:
            cid = str(company.get("id"))
            try:
                projects = await procore_client.list_projects(settings, cid)
            except ProcoreError:
                projects = []
            for project in projects:
                mapped = _map_project(project, cid)
                rows += (
                    f"<tr><td>{company.get('name','')}</td><td>{cid}</td>"
                    f"<td>{mapped['name']}</td><td><code>{mapped['id']}</code></td>"
                    f"<td>{mapped['code']}</td></tr>"
                )
    except ProcoreError as exc:
        return HTMLResponse(
            f"<h2>Connected, but project lookup failed</h2><pre>{exc.message}</pre>", status_code=200
        )

    return HTMLResponse(
        "<h2>Procore connected ✅</h2>"
        "<p>Tokens were saved to your local <code>.env</code>. "
        "Copy a project ID into <code>PROCORE_PROJECT_ID</code> (and set "
        "<code>PROCORE_ENABLED=true</code>) to make it the backend default, "
        "or just pick the project in the app.</p>"
        "<table border=1 cellpadding=6 cellspacing=0>"
        "<tr><th>Company</th><th>Company ID</th><th>Project</th><th>Project ID</th><th>Code</th></tr>"
        f"{rows or '<tr><td colspan=5>No projects returned</td></tr>'}"
        "</table>"
    )


@app.post("/api/procore/oauth/start")
async def procore_oauth_start():
    settings = get_settings()
    try:
        state = secrets.token_urlsafe(16)
        _OAUTH_STATES.add(state)
        _OAUTH_APP_STATES.add(state)
        return {"authorizationURL": procore_client.build_authorize_url(settings, state), "state": state}
    except ProcoreError as error:
        raise HTTPException(status_code=error.status_code, detail=_procore_detail(error)) from error


@app.post("/api/procore/oauth/complete")
async def procore_oauth_complete(body: OAuthCompleteBody):
    parsed = urlparse(body.callbackURL)
    query = parse_qs(parsed.query)
    code = (query.get("code") or [None])[0]
    if not code:
        raise HTTPException(status_code=400, detail={"code": "missing_code", "message": "callbackURL had no authorization code."})
    settings = get_settings()
    try:
        await procore_client.exchange_code(settings, code)
        live = await _live_settings()
        await _audit(live, "oauth.completed", "procore_connection")
        return await _session_payload(live)
    except ProcoreError as error:
        raise HTTPException(status_code=error.status_code, detail=_procore_detail(error)) from error


@app.get("/api/auth/session")
async def auth_session(request: Request):
    settings = await _live_settings()
    if not settings.procore_has_token:
        raise HTTPException(status_code=401, detail={"code": "no_session", "message": "Not connected to Procore."})
    return await _session_payload(settings)


@app.post("/api/auth/refresh")
async def auth_refresh():
    settings = await _live_settings()
    try:
        await procore_client.refresh_tokens(settings)
        return await _session_payload(await _live_settings())
    except ProcoreError as error:
        raise HTTPException(status_code=error.status_code, detail=_procore_detail(error)) from error


@app.post("/api/auth/signout")
async def auth_signout():
    from .config import persist_env_values

    persist_env_values({"PROCORE_ACCESS_TOKEN": "", "PROCORE_REFRESH_TOKEN": "", "PROCORE_TOKEN_ACQUIRED_AT": ""})
    _SESSION_TOKENS.clear()
    return {"ok": True}


# --- Procore data endpoints -----------------------------------------------


@app.get("/api/procore/companies")
async def procore_companies():
    try:
        settings = await procore_client.get_valid_settings()
        companies = await procore_client.list_companies(settings)
        return {"companies": [{"id": str(c.get("id")), "name": c.get("name", "")} for c in companies]}
    except ProcoreError as error:
        raise HTTPException(status_code=error.status_code, detail=_procore_detail(error)) from error


@app.get("/api/procore/projects")
async def procore_projects(company_id: str | None = None):
    try:
        settings = await procore_client.get_valid_settings()
        cid = company_id or settings.procore_company_id
        if not cid:
            companies = await procore_client.list_companies(settings)
            cid = str(companies[0].get("id")) if companies else ""
        if not cid:
            return {"projects": []}
        projects = await procore_client.list_projects(settings, cid)
        mapped = [_map_project(p, cid) for p in projects]
        await _cache_projects(settings, mapped)
        return {"projects": mapped}
    except ProcoreError as error:
        raise HTTPException(status_code=error.status_code, detail=_procore_detail(error)) from error


@app.get("/api/procore/directory")
async def procore_directory(company_id: str, project_id: str):
    try:
        settings = await procore_client.get_valid_settings()
        people = await procore_client.list_directory(settings, company_id, project_id)
        return {"people": [_map_person(p) for p in people]}
    except ProcoreError as error:
        raise HTTPException(status_code=error.status_code, detail=_procore_detail(error)) from error


@app.get("/api/procore/rfi-managers")
async def procore_rfi_managers(company_id: str, project_id: str):
    # Only users Procore accepts as an RFI manager (a subset of the directory),
    # so the app's manager picker can never produce an invalid submit.
    try:
        settings = await procore_client.get_valid_settings()
        people = await procore_client.list_potential_rfi_managers(settings, company_id, project_id)
        return {"people": [_map_person(p) for p in people]}
    except ProcoreError as error:
        raise HTTPException(status_code=error.status_code, detail=_procore_detail(error)) from error


@app.post("/api/procore/rfis")
async def procore_create_rfi(body: RFISubmitBody, request: Request):
    if not body.projectID or not body.companyID:
        raise HTTPException(status_code=400, detail={"code": "missing_destination", "message": "projectID and companyID are required."})
    idem = body.idempotencyKey or request.headers.get("Idempotency-Key") or ""
    try:
        settings = await procore_client.get_valid_settings()

        # Idempotency: if this key already produced a Procore RFI, return it
        # instead of creating a duplicate (survives restarts + multiple devices).
        if token_store.use_supabase(settings) and idem:
            store = SupabaseStore(settings)
            existing = await store.select("rfi_submission_records", filters={"idempotency_key": idem}, limit=1)
            if existing and existing[0].get("procore_rfi_id"):
                rec = existing[0]
                return {"rfi": {"id": rec["procore_rfi_id"], "number": rec.get("procore_rfi_number") or ""}}

        created = await procore_client.create_rfi(
            settings,
            body.companyID,
            body.projectID,
            subject=body.subject,
            question=body.question,
            due_date=body.dueDate,
            rfi_manager_id=body.rfiManagerProcoreID,
            assignee_ids=body.assigneeProcoreIDs,
            specification=body.specification,
            drawing=body.drawing,
            location=body.location,
            cost_code=body.costCode,
            reference=body.reference,
            project_stage=body.rfiStage,
            is_private=body.isPrivate,
            prefix=body.numberPrefix,
        )
        rfi = created.get("rfi") if isinstance(created, dict) and "rfi" in created else created
        rfi = rfi or {}
        rfi_id = str(rfi.get("id") or "")
        # Prefer full_number (prefix + number, e.g. "RFI-008") for display.
        rfi_number = str(rfi.get("full_number") or rfi.get("number") or "")

        if token_store.use_supabase(settings) and idem:
            try:
                await SupabaseStore(settings).upsert("rfi_submission_records", {
                    "idempotency_key": idem,
                    "local_rfi_id": body.localID or str(uuid.uuid4()),
                    "user_id": await token_store.owner_user_id(settings),
                    "procore_rfi_id": rfi_id or None,
                    "procore_rfi_number": rfi_number or None,
                    "status": "created" if rfi_id else "failed",
                    # Minimized — no raw question/transcript text.
                    "request_payload": {"subject": body.subject, "companyID": body.companyID, "projectID": body.projectID},
                    "response_payload": {"id": rfi_id, "number": rfi_number},
                }, on_conflict="idempotency_key")
                await _audit(settings, "rfi.created", "rfi", rfi_id or None, {"number": rfi_number})
            except SupabaseError:
                pass

        return {"rfi": {"id": rfi_id, "number": rfi_number}}
    except ProcoreError as error:
        raise HTTPException(status_code=error.status_code, detail=_procore_detail(error)) from error


@app.put("/api/procore/rfis/{rfi_id}")
async def procore_update_rfi(rfi_id: str, body: RFISubmitBody):
    if not body.projectID or not body.companyID:
        raise HTTPException(status_code=400, detail={"code": "missing_destination", "message": "projectID and companyID are required."})
    try:
        settings = await procore_client.get_valid_settings()
        updated = await procore_client.update_rfi(
            settings,
            body.companyID,
            body.projectID,
            rfi_id,
            subject=body.subject,
            question=body.question,
            due_date=body.dueDate,
            location=body.location,
            rfi_manager_id=body.rfiManagerProcoreID,
            assignee_ids=body.assigneeProcoreIDs,
            cost_code=body.costCode,
            reference=body.reference,
            project_stage=body.rfiStage,
            is_private=body.isPrivate,
            prefix=body.numberPrefix,
        )
        rfi = updated.get("rfi") if isinstance(updated, dict) and "rfi" in updated else updated
        rfi = rfi or {}
        return {"rfi": {"id": str(rfi.get("id") or rfi_id), "number": str(rfi.get("full_number") or rfi.get("number") or "")}}
    except ProcoreError as error:
        raise HTTPException(status_code=error.status_code, detail=_procore_detail(error)) from error


@app.get("/api/procore/rfis/{rfi_id}/status")
async def procore_rfi_status(rfi_id: str, company_id: str, project_id: str):
    try:
        settings = await procore_client.get_valid_settings()
        rfi = await procore_client.get_rfi(settings, company_id, project_id, rfi_id)
        return _map_status(rfi or {})
    except ProcoreError as error:
        raise HTTPException(status_code=error.status_code, detail=_procore_detail(error)) from error


@app.get("/api/procore/rfis/{rfi_id}/attachments/{attachment_id}")
async def procore_rfi_attachment_download(rfi_id: str, attachment_id: str, company_id: str, project_id: str):
    """Streams a thread attachment (office PDF/screenshot) to the app. Fetches the
    signed Procore URL server-side with the access token so the device never sees
    the token; the attachment id is resolved within this RFI to avoid SSRF."""
    try:
        settings = await procore_client.get_valid_settings()
        rfi = await procore_client.get_rfi(settings, company_id, project_id, rfi_id)
    except ProcoreError as error:
        raise HTTPException(status_code=error.status_code, detail=_procore_detail(error)) from error

    match = _find_attachment_url(rfi or {}, attachment_id)
    if match is None:
        raise HTTPException(status_code=404, detail={"code": "attachment_not_found", "message": "No such attachment on this RFI."})
    url, filename = match

    async with httpx.AsyncClient(timeout=60, follow_redirects=True) as client:
        resp = await client.get(url, headers={"Authorization": f"Bearer {settings.procore_access_token}"})
    if resp.status_code >= 400:
        raise HTTPException(status_code=502, detail={"code": "attachment_fetch_failed", "message": f"Procore returned HTTP {resp.status_code}."})

    media_type = resp.headers.get("content-type") or _guess_content_type(filename)
    return Response(
        content=resp.content,
        media_type=media_type,
        headers={"Content-Disposition": _content_disposition(filename)},
    )


@app.post("/api/procore/rfis/{rfi_id}/attachments")
async def procore_rfi_attachment(
    rfi_id: str,
    company_id: str,
    project_id: str,
    request: Request,
    attachment: UploadFile | None = File(default=None),
    file: UploadFile | None = File(default=None),
):
    upload = attachment or file
    if upload is None:
        raise HTTPException(status_code=400, detail={"code": "missing_attachment", "message": "Multipart body must include an attachment field."})
    content = await upload.read()
    try:
        settings = await procore_client.get_valid_settings()
        result = await procore_client.upload_rfi_attachment(
            settings,
            company_id,
            project_id,
            rfi_id,
            upload.filename or "attachment",
            content,
            upload.content_type or "application/octet-stream",
        )
        items = result if isinstance(result, list) else [result]
        first = items[0] if items and isinstance(items[0], dict) else {}
        attachment_id = str(first.get("id") or "")

        if token_store.use_supabase(settings):
            idem = request.headers.get("Idempotency-Key") or f"{rfi_id}-att-{attachment_id or uuid.uuid4()}"
            try:
                await SupabaseStore(settings).upsert("rfi_attachment_records", {
                    "idempotency_key": idem,
                    "local_attachment_id": str(uuid.uuid4()),
                    "procore_attachment_id": attachment_id or None,
                    "file_name": upload.filename or "",
                    "mime_type": upload.content_type or "",
                    "upload_state": "uploaded" if attachment_id else "failed",
                }, on_conflict="idempotency_key")
                await _audit(settings, "attachment.uploaded", "rfi", rfi_id, {"attachment_id": attachment_id})
            except SupabaseError:
                pass

        return {"data": {"attachment": {"id": attachment_id}}}
    except ProcoreError as error:
        raise HTTPException(status_code=error.status_code, detail=_procore_detail(error)) from error


@app.patch("/api/procore/rfis/{rfi_id}")
async def procore_rfi_note(rfi_id: str, company_id: str, project_id: str, body: RFINoteBody):
    # A logged field note is recorded as an RFI reply (validated against the sandbox).
    try:
        settings = await procore_client.get_valid_settings()
        await procore_client._request(
            settings,
            "POST",
            f"/rest/v1.0/projects/{project_id}/rfis/{rfi_id}/replies",
            company_id=company_id,
            params={"company_id": company_id},
            json_body={"reply": {"body": body.note or body.loggedNote}},
        )
        return {"ok": True}
    except ProcoreError as error:
        raise HTTPException(status_code=error.status_code, detail=_procore_detail(error)) from error


@app.post("/api/procore/context")
async def procore_context(request: ExtractionRequest) -> dict[str, object]:
    # Placeholder until Procore search/context retrieval is wired. Returning an
    # empty summary keeps the optional app call non-fatal.
    return {"summary": "", "sourceLabel": "Procore", "relatedRecordID": None}

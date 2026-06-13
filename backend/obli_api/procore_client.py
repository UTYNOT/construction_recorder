"""Procore OAuth + REST client for the Obli backend.

This module owns all Procore network calls so secrets never reach the iOS app.
Tokens captured by the OAuth callback are persisted back to the local ``.env`` via
``config.persist_env_values`` so they survive a server restart during development.

Procore REST conventions used here:
- Most company/project-scoped calls require the ``Procore-Company-Id`` header.
- The sandbox API base is ``https://sandbox.procore.com``; OAuth lives on
  ``https://login-sandbox.procore.com``.

Write paths (RFI create, attachment upload, note) are implemented to Procore's
documented contract but must be validated against a live sandbox project — the
exact required fields vary by company RFI configuration.
"""

from __future__ import annotations

import time
from typing import Any
from urllib.parse import urlencode

import httpx

from . import token_store
from .config import Settings, get_settings, persist_env_values


class ProcoreError(Exception):
    def __init__(self, status_code: int, code: str, message: str) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.code = code
        self.message = message


def _require_oauth(settings: Settings) -> None:
    if not settings.procore_oauth_configured:
        raise ProcoreError(
            503,
            "procore_oauth_not_configured",
            "PROCORE_CLIENT_ID, PROCORE_CLIENT_SECRET, and PROCORE_REDIRECT_URI are required.",
        )


def build_authorize_url(settings: Settings, state: str | None = None) -> str:
    _require_oauth(settings)
    params = {
        "response_type": "code",
        "client_id": settings.procore_client_id,
        "redirect_uri": settings.procore_redirect_uri,
    }
    if state:
        params["state"] = state
    return f"{settings.procore_oauth_base_url}/oauth/authorize?{urlencode(params)}"


async def _identity_from_me(settings: Settings) -> dict[str, Any]:
    """Procore /me → the fields we store on the owner profile/connection."""
    try:
        me = await _request(settings, "GET", "/rest/v1.0/me") or {}
    except ProcoreError:
        return {}
    return {
        "email": me.get("login") or me.get("email"),
        "display_name": me.get("name"),
        "procore_user_id": str(me.get("id")) if me.get("id") else None,
        "procore_company_id": settings.procore_company_id or None,
    }


def _persist_token_payload(payload: dict[str, Any]) -> None:
    values: dict[str, str] = {}
    if payload.get("access_token"):
        values["PROCORE_ACCESS_TOKEN"] = str(payload["access_token"])
    if payload.get("refresh_token"):
        values["PROCORE_REFRESH_TOKEN"] = str(payload["refresh_token"])
    if payload.get("expires_in"):
        values["PROCORE_EXPIRES_IN"] = str(payload["expires_in"])
    # Procore returns created_at (unix seconds); fall back to now.
    acquired_at = payload.get("created_at") or time.time()
    values["PROCORE_TOKEN_ACQUIRED_AT"] = str(int(float(acquired_at)))
    if values:
        persist_env_values(values)


async def exchange_code(settings: Settings, code: str) -> dict[str, Any]:
    _require_oauth(settings)
    async with httpx.AsyncClient(timeout=30) as client:
        response = await client.post(
            f"{settings.procore_oauth_base_url}/oauth/token",
            data={
                "grant_type": "authorization_code",
                "code": code,
                "client_id": settings.procore_client_id,
                "client_secret": settings.procore_client_secret,
                "redirect_uri": settings.procore_redirect_uri,
            },
        )
    if response.status_code >= 400:
        raise ProcoreError(response.status_code, "procore_token_exchange_failed", _error_text(response))
    payload = response.json()
    if token_store.use_supabase(settings):
        # Connect: stamp the token onto settings so /me works, resolve the owner
        # identity, and store the encrypted connection. Fall back to .env if the
        # owner couldn't be attached.
        settings.procore_access_token = str(payload.get("access_token") or "")
        identity = await _identity_from_me(settings)
        if not await token_store.persist_supabase_token(settings, payload, identity):
            _persist_token_payload(payload)
    else:
        _persist_token_payload(payload)
    return payload


async def refresh_tokens(settings: Settings) -> dict[str, Any]:
    _require_oauth(settings)
    if not settings.procore_refresh_token:
        raise ProcoreError(401, "procore_no_refresh_token", "No Procore refresh token is stored. Reconnect Procore.")
    async with httpx.AsyncClient(timeout=30) as client:
        response = await client.post(
            f"{settings.procore_oauth_base_url}/oauth/token",
            data={
                "grant_type": "refresh_token",
                "refresh_token": settings.procore_refresh_token,
                "client_id": settings.procore_client_id,
                "client_secret": settings.procore_client_secret,
            },
        )
    if response.status_code >= 400:
        raise ProcoreError(response.status_code, "procore_token_refresh_failed", _error_text(response))
    payload = response.json()
    if token_store.use_supabase(settings):
        if not await token_store.persist_supabase_token(settings, payload, None):
            _persist_token_payload(payload)
    else:
        _persist_token_payload(payload)
    return payload


def _token_is_expired(settings: Settings, leeway: int = 120) -> bool:
    if not settings.procore_token_acquired_at:
        return False
    expiry = settings.procore_token_acquired_at + settings.procore_expires_in
    return expiry <= time.time() + leeway


async def get_valid_settings() -> Settings:
    """Return settings with a non-expired access token, refreshing if needed.
    In Supabase mode the token comes from the encrypted `procore_connections`
    row, not `.env`."""
    settings = get_settings()
    if token_store.use_supabase(settings):
        settings = await token_store.load_supabase_token(settings)
    if not settings.procore_has_token:
        raise ProcoreError(401, "procore_not_connected", "Procore is not connected. Visit /auth/procore/connect.")
    if _token_is_expired(settings):
        await refresh_tokens(settings)
        settings = get_settings()
        if token_store.use_supabase(settings):
            settings = await token_store.load_supabase_token(settings)
    return settings


def _error_text(response: httpx.Response) -> str:
    try:
        body = response.json()
    except ValueError:
        return response.text or f"Procore returned HTTP {response.status_code}."
    if isinstance(body, dict):
        for key in ("message", "error_description", "error", "errors"):
            if body.get(key):
                value = body[key]
                return str(value) if not isinstance(value, (dict, list)) else f"{key}: {value}"
    return f"Procore returned HTTP {response.status_code}."


async def _request(
    settings: Settings,
    method: str,
    path: str,
    *,
    company_id: str | None = None,
    params: dict[str, Any] | None = None,
    json_body: dict[str, Any] | None = None,
    files: dict[str, Any] | None = None,
    data: dict[str, Any] | None = None,
) -> Any:
    headers = {"Authorization": f"Bearer {settings.procore_access_token}", "Accept": "application/json"}
    if company_id:
        headers["Procore-Company-Id"] = str(company_id)
    url = f"{settings.procore_base_url}{path}"
    async with httpx.AsyncClient(timeout=60) as client:
        response = await client.request(
            method,
            url,
            headers=headers,
            params=params,
            json=json_body,
            files=files,
            data=data,
        )
    if response.status_code == 401:
        raise ProcoreError(401, "procore_unauthorized", "Procore rejected the access token. Reconnect Procore.")
    if response.status_code >= 400:
        raise ProcoreError(response.status_code, "procore_request_failed", _error_text(response))
    if response.status_code == 204 or not response.content:
        return None
    return response.json()


# --- Read endpoints -------------------------------------------------------


async def list_companies(settings: Settings) -> list[dict[str, Any]]:
    payload = await _request(settings, "GET", "/rest/v1.0/companies", params={"per_page": 100})
    return payload if isinstance(payload, list) else payload.get("data", [])


async def list_projects(settings: Settings, company_id: str) -> list[dict[str, Any]]:
    payload = await _request(
        settings,
        "GET",
        "/rest/v1.0/projects",
        company_id=company_id,
        params={"company_id": company_id, "per_page": 100},
    )
    return payload if isinstance(payload, list) else payload.get("data", [])


async def list_directory(settings: Settings, company_id: str, project_id: str) -> list[dict[str, Any]]:
    payload = await _request(
        settings,
        "GET",
        f"/rest/v1.0/projects/{project_id}/users",
        company_id=company_id,
        params={"company_id": company_id, "per_page": 200},
    )
    return payload if isinstance(payload, list) else payload.get("data", [])


async def list_potential_rfi_managers(settings: Settings, company_id: str, project_id: str) -> list[dict[str, Any]]:
    payload = await _request(
        settings,
        "GET",
        f"/rest/v1.0/projects/{project_id}/rfis/potential_rfi_managers",
        company_id=company_id,
        params={"company_id": company_id},
    )
    return payload if isinstance(payload, list) else payload.get("data", [])


# --- Write endpoints (validate against a live sandbox project) ------------


async def create_rfi(
    settings: Settings,
    company_id: str,
    project_id: str,
    *,
    subject: str,
    question: str,
    due_date: str | None,
    rfi_manager_id: str | None,
    assignee_ids: list[str],
    specification: str = "",
    drawing: str = "",
    location: str = "",
    cost_code: str = "",
    reference: str = "",
    project_stage: str = "",
    is_private: bool = False,
    prefix: str = "",
) -> dict[str, Any]:
    # Procore requires a valid rfi_manager_id from the project's potential RFI
    # managers. Fall back to the first eligible manager when the app didn't pin one.
    resolved_manager = rfi_manager_id
    if not resolved_manager:
        managers = await list_potential_rfi_managers(settings, company_id, project_id)
        if managers:
            resolved_manager = str(managers[0].get("id"))
    if not resolved_manager:
        raise ProcoreError(
            422,
            "procore_no_rfi_manager",
            "Procore requires an RFI manager and none could be resolved for this project.",
        )

    # Most Procore RFI configurations require at least one assignee. Fall back to
    # the RFI manager when the app didn't supply assignees.
    resolved_assignees = [a for a in assignee_ids if a] or [resolved_manager]

    rfi: dict[str, Any] = {
        "subject": subject,
        "question": {"body": question},
        "rfi_manager_id": int_or_str(resolved_manager),
        "assignee_ids": [int_or_str(a) for a in resolved_assignees],
    }
    if due_date:
        rfi["due_date"] = due_date
    if location:
        rfi["location"] = location
    if cost_code:
        rfi["cost_code"] = cost_code
    if reference:
        rfi["reference"] = reference
    if project_stage:
        rfi["project_stage"] = project_stage
    if prefix:
        rfi["prefix"] = prefix
    if is_private:
        rfi["private"] = True
    body = {"project_id": int_or_str(project_id), "rfi": rfi}
    return await _request(
        settings,
        "POST",
        f"/rest/v1.0/projects/{project_id}/rfis",
        company_id=company_id,
        params={"company_id": company_id},
        json_body=body,
    )


async def update_rfi(
    settings: Settings,
    company_id: str,
    project_id: str,
    rfi_id: str,
    *,
    subject: str | None = None,
    question: str | None = None,
    due_date: str | None = None,
    location: str | None = None,
    rfi_manager_id: str | None = None,
    assignee_ids: list[str] | None = None,
    cost_code: str | None = None,
    reference: str | None = None,
    project_stage: str | None = None,
    is_private: bool | None = None,
    prefix: str | None = None,
) -> dict[str, Any]:
    # Patch the fields that are safe to change after creation. The question body
    # lives under `question` (same shape as create); patching it pushes the user's
    # edited wording to Procore. (Clarifications can still go via a reply.)
    rfi: dict[str, Any] = {}
    if subject is not None:
        rfi["subject"] = subject
    if question is not None and question.strip():
        rfi["question"] = {"body": question}
    if due_date:
        rfi["due_date"] = due_date
    if location is not None:
        rfi["location"] = location
    if rfi_manager_id:
        rfi["rfi_manager_id"] = int_or_str(rfi_manager_id)
    if assignee_ids:
        rfi["assignee_ids"] = [int_or_str(a) for a in assignee_ids]
    if cost_code is not None:
        rfi["cost_code"] = cost_code
    if reference is not None:
        rfi["reference"] = reference
    if project_stage is not None:
        rfi["project_stage"] = project_stage
    if prefix:
        rfi["prefix"] = prefix
    if is_private is not None:
        rfi["private"] = is_private

    return await _request(
        settings,
        "PATCH",
        f"/rest/v1.0/projects/{project_id}/rfis/{rfi_id}",
        company_id=company_id,
        params={"company_id": company_id},
        json_body={"rfi": rfi},
    )


async def get_rfi(settings: Settings, company_id: str, project_id: str, rfi_id: str) -> dict[str, Any]:
    return await _request(
        settings,
        "GET",
        f"/rest/v1.0/projects/{project_id}/rfis/{rfi_id}",
        company_id=company_id,
        params={"company_id": company_id},
    )


# Validated on the sandbox (2026-06-13). The naive /rfis/{id}/attachments path
# 404s; the real flow is Procore's File Uploads service:
#   1. POST /rest/v1.1/companies/{cid}/uploads -> {uuid, url, fields} (signed S3 form)
#   2. POST the file to that S3 url with the returned fields (no auth, file last)
#   3. PATCH the RFI's question with attachments:[uuid] (the question BODY is
#      required or Procore rejects with "body can't be blank"). This appends to
#      the RFI Request's attachments (top-level rfi.attachments is ignored, and a
#      reply silently drops these fields).
async def upload_rfi_attachment(
    settings: Settings,
    company_id: str,
    project_id: str,
    rfi_id: str,
    filename: str,
    content: bytes,
    mime_type: str,
) -> dict[str, Any]:
    # 1. Reserve an upload slot.
    upload = await _request(
        settings,
        "POST",
        f"/rest/v1.1/companies/{company_id}/uploads",
        company_id=company_id,
        json_body={"response_filename": filename, "response_content_type": mime_type},
    )
    upload_uuid = upload.get("uuid")
    s3_url = upload.get("url")
    s3_fields = upload.get("fields") or {}
    if not upload_uuid or not s3_url:
        raise ProcoreError(502, "upload_init_failed", "Procore did not return an upload slot.")

    # 2. Push the bytes straight to S3 using the signed form (no bearer token).
    async with httpx.AsyncClient(timeout=120) as client:
        s3_response = await client.post(s3_url, data=s3_fields, files={"file": (filename, content, mime_type)})
    if s3_response.status_code not in (200, 201, 204):
        raise ProcoreError(502, "upload_storage_failed", f"Storage upload failed (HTTP {s3_response.status_code}).")

    # 3. Attach to the RFI's question. The body is required on a question update.
    rfi = await get_rfi(settings, company_id, project_id, rfi_id)
    question = (rfi.get("questions") or [{}])[0] if isinstance(rfi, dict) else {}
    body = question.get("plain_text_body") or question.get("body") or ""
    await _request(
        settings,
        "PATCH",
        f"/rest/v1.0/projects/{project_id}/rfis/{rfi_id}",
        company_id=company_id,
        params={"company_id": company_id},
        json_body={"rfi": {"question": {"body": body, "attachments": [upload_uuid]}}},
    )

    # Return the newest question attachment id so the app can record it.
    updated = await get_rfi(settings, company_id, project_id, rfi_id)
    attachments = ((updated.get("questions") or [{}])[0].get("attachments") or []) if isinstance(updated, dict) else []
    newest = attachments[-1] if attachments else {}
    return {"id": str(newest.get("id") or upload_uuid)}


def int_or_str(value: str) -> Any:
    """Procore IDs are integers; coerce numeric strings, leave others untouched."""
    try:
        return int(value)
    except (TypeError, ValueError):
        return value

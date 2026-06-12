from __future__ import annotations

import json

import httpx
from fastapi import FastAPI, File, HTTPException, UploadFile
from pydantic import BaseModel, Field

from .config import get_settings


app = FastAPI(title="Obli API", version="0.1.0")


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
    settings = get_settings()
    return {
        "ok": True,
        "service": "obli-api",
        "runtime": "fastapi",
        "mode": "procore" if settings.procore_enabled else "mock",
        "openAIConfigured": settings.openai_configured,
        "procoreConfigured": settings.procore_configured,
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
    async with httpx.AsyncClient(timeout=120) as client:
        response = await client.post(
            "https://api.openai.com/v1/audio/transcriptions",
            headers={"Authorization": f"Bearer {api_key}"},
            data={"model": model},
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

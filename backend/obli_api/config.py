from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path


ROOT_DIR = Path(__file__).resolve().parents[2]


def _env_path(path: Path | None = None) -> Path:
    return path or ROOT_DIR / ".env"


def load_dotenv(path: Path | None = None) -> None:
    env_path = _env_path(path)
    if not env_path.exists():
        return

    for raw_line in env_path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        key = key.strip()
        value = value.strip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in {"'", '"'}:
            value = value[1:-1]
        os.environ.setdefault(key, value)


def persist_env_values(values: dict[str, str], path: Path | None = None) -> None:
    """Update or append keys in the local .env and the live process environment.

    Used to persist Procore OAuth tokens captured by the callback so they survive
    a server restart. Lines that already exist are rewritten in place; new keys are
    appended. Comments and unrelated lines are preserved.
    """
    env_path = _env_path(path)
    existing_lines = env_path.read_text(encoding="utf-8").splitlines() if env_path.exists() else []
    remaining = dict(values)
    updated_lines: list[str] = []

    for raw_line in existing_lines:
        stripped = raw_line.strip()
        if not stripped or stripped.startswith("#") or "=" not in stripped:
            updated_lines.append(raw_line)
            continue
        key = stripped.split("=", 1)[0].strip()
        if key in remaining:
            updated_lines.append(f"{key}={remaining.pop(key)}")
        else:
            updated_lines.append(raw_line)

    for key, value in remaining.items():
        updated_lines.append(f"{key}={value}")

    env_path.write_text("\n".join(updated_lines) + "\n", encoding="utf-8")

    # Reflect immediately in the running process so the next request sees the tokens.
    for key, value in values.items():
        os.environ[key] = value


PROCORE_ENV_URLS = {
    "sandbox": ("https://sandbox.procore.com", "https://login-sandbox.procore.com"),
    "production": ("https://api.procore.com", "https://login.procore.com"),
}


def procore_env_defaults(env: str) -> tuple[str, str]:
    """Derive (api_base_url, oauth_base_url) from a PROCORE_ENV value.

    The single switch for moving to a real Procore account later: set
    PROCORE_ENV=production (+ production client credentials) and everything else
    flows from here. Unknown values fall back to sandbox.
    """
    key = (env or "sandbox").strip().lower()
    if key in {"production", "prod"}:
        return PROCORE_ENV_URLS["production"]
    return PROCORE_ENV_URLS["sandbox"]


@dataclass(frozen=True)
class Settings:
    port: int = 8787
    openai_api_key: str = ""
    transcription_model: str = "gpt-4o-transcribe"
    rfi_extraction_model: str = "gpt-5.4-mini"
    procore_enabled: bool = False
    procore_env: str = "sandbox"
    procore_client_id: str = ""
    procore_client_secret: str = ""
    procore_redirect_uri: str = ""
    procore_base_url: str = "https://sandbox.procore.com"
    procore_oauth_base_url: str = "https://login-sandbox.procore.com"
    procore_access_token: str = ""
    procore_refresh_token: str = ""
    procore_expires_in: int = 7200
    procore_token_acquired_at: float = 0.0
    procore_company_id: str = ""
    procore_project_id: str = ""
    procore_rfi_manager_id: str = ""
    supabase_url: str = ""
    supabase_service_role_key: str = ""
    supabase_anon_key: str = ""
    token_enc_key: str = ""

    @property
    def openai_configured(self) -> bool:
        return bool(self.openai_api_key)

    @property
    def supabase_enabled(self) -> bool:
        """The backend uses Supabase as its datastore only when it has the
        service-role key (writes bypass RLS). Without it, persistence falls back
        to `.env` so local dev + tests keep working unchanged."""
        return bool(self.supabase_url and self.supabase_service_role_key)

    @property
    def procore_oauth_configured(self) -> bool:
        return bool(self.procore_client_id and self.procore_client_secret and self.procore_redirect_uri)

    @property
    def procore_has_token(self) -> bool:
        return bool(self.procore_access_token)

    @property
    def procore_configured(self) -> bool:
        return bool(self.procore_access_token and self.procore_company_id and self.procore_project_id)

    @property
    def supabase_configured(self) -> bool:
        return bool(self.supabase_url and (self.supabase_service_role_key or self.supabase_anon_key))


def _float(value: str | None) -> float:
    try:
        return float(value) if value else 0.0
    except ValueError:
        return 0.0


def _int(value: str | None, default: int) -> int:
    try:
        return int(value) if value else default
    except ValueError:
        return default


def get_settings() -> Settings:
    load_dotenv()
    _env_api_default, _env_oauth_default = procore_env_defaults(os.environ.get("PROCORE_ENV", "sandbox"))
    return Settings(
        port=_int(os.environ.get("PORT"), 8787),
        openai_api_key=os.environ.get("OPENAI_API_KEY", ""),
        transcription_model=os.environ.get("TRANSCRIPTION_MODEL") or "gpt-4o-transcribe",
        rfi_extraction_model=os.environ.get("RFI_EXTRACTION_MODEL") or "gpt-5.4-mini",
        procore_enabled=os.environ.get("PROCORE_ENABLED", "").lower() == "true",
        procore_env=(os.environ.get("PROCORE_ENV") or "sandbox").strip().lower(),
        procore_client_id=os.environ.get("PROCORE_CLIENT_ID", ""),
        procore_client_secret=os.environ.get("PROCORE_CLIENT_SECRET", ""),
        procore_redirect_uri=os.environ.get("PROCORE_REDIRECT_URI", ""),
        procore_base_url=(os.environ.get("PROCORE_API_BASE_URL") or os.environ.get("PROCORE_BASE_URL") or _env_api_default).rstrip("/"),
        procore_oauth_base_url=(os.environ.get("PROCORE_OAUTH_BASE_URL") or _env_oauth_default).rstrip("/"),
        procore_access_token=os.environ.get("PROCORE_ACCESS_TOKEN", ""),
        procore_refresh_token=os.environ.get("PROCORE_REFRESH_TOKEN", ""),
        procore_expires_in=_int(os.environ.get("PROCORE_EXPIRES_IN"), 7200),
        procore_token_acquired_at=_float(os.environ.get("PROCORE_TOKEN_ACQUIRED_AT")),
        procore_company_id=os.environ.get("PROCORE_COMPANY_ID", ""),
        procore_project_id=os.environ.get("PROCORE_PROJECT_ID", ""),
        procore_rfi_manager_id=os.environ.get("PROCORE_RFI_MANAGER_ID", ""),
        supabase_url=os.environ.get("SUPABASE_URL", "").rstrip("/"),
        supabase_service_role_key=os.environ.get("SUPABASE_SERVICE_ROLE_KEY", ""),
        supabase_anon_key=os.environ.get("SUPABASE_ANON_KEY", ""),
        token_enc_key=os.environ.get("OBLI_TOKEN_ENC_KEY", ""),
    )

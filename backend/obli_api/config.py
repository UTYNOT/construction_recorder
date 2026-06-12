from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path


ROOT_DIR = Path(__file__).resolve().parents[2]


def load_dotenv(path: Path | None = None) -> None:
    env_path = path or ROOT_DIR / ".env"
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


@dataclass(frozen=True)
class Settings:
    port: int
    openai_api_key: str
    transcription_model: str
    rfi_extraction_model: str
    procore_enabled: bool
    procore_access_token: str
    procore_company_id: str
    procore_project_id: str
    supabase_url: str
    supabase_service_role_key: str
    supabase_anon_key: str

    @property
    def openai_configured(self) -> bool:
        return bool(self.openai_api_key)

    @property
    def procore_configured(self) -> bool:
        return bool(self.procore_access_token and self.procore_company_id and self.procore_project_id)

    @property
    def supabase_configured(self) -> bool:
        return bool(self.supabase_url and (self.supabase_service_role_key or self.supabase_anon_key))


def get_settings() -> Settings:
    load_dotenv()
    return Settings(
        port=int(os.environ.get("PORT") or "8787"),
        openai_api_key=os.environ.get("OPENAI_API_KEY", ""),
        transcription_model=os.environ.get("TRANSCRIPTION_MODEL") or "gpt-4o-transcribe",
        rfi_extraction_model=os.environ.get("RFI_EXTRACTION_MODEL") or "gpt-5.4-mini",
        procore_enabled=os.environ.get("PROCORE_ENABLED", "").lower() == "true",
        procore_access_token=os.environ.get("PROCORE_ACCESS_TOKEN", ""),
        procore_company_id=os.environ.get("PROCORE_COMPANY_ID", ""),
        procore_project_id=os.environ.get("PROCORE_PROJECT_ID", ""),
        supabase_url=os.environ.get("SUPABASE_URL", ""),
        supabase_service_role_key=os.environ.get("SUPABASE_SERVICE_ROLE_KEY", ""),
        supabase_anon_key=os.environ.get("SUPABASE_ANON_KEY", ""),
    )

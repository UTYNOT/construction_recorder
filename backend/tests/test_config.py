from __future__ import annotations

import os

from obli_api.config import Settings, load_dotenv


def test_load_dotenv_does_not_override_existing_values(tmp_path, monkeypatch):
    env_file = tmp_path / ".env"
    env_file.write_text("OPENAI_API_KEY=file-key\nPORT=8787\n", encoding="utf-8")
    monkeypatch.setenv("OPENAI_API_KEY", "existing-key")
    monkeypatch.delenv("PORT", raising=False)

    load_dotenv(env_file)

    assert os.environ["OPENAI_API_KEY"] == "existing-key"
    assert os.environ["PORT"] == "8787"


def test_settings_readiness_flags():
    settings = Settings(
        port=8787,
        openai_api_key="sk-test",
        transcription_model="gpt-4o-transcribe",
        rfi_extraction_model="gpt-5.4-mini",
        procore_enabled=False,
        procore_access_token="",
        procore_company_id="",
        procore_project_id="",
        supabase_url="https://example.supabase.co",
        supabase_service_role_key="",
        supabase_anon_key="anon",
    )

    assert settings.openai_configured is True
    assert settings.procore_configured is False
    assert settings.supabase_configured is True

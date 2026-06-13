import asyncio

from obli_api.config import Settings
from obli_api.supabase_store import SupabaseStore


def test_disabled_store_is_noop():
    # No url/service-role key → datastore is off and every method is safe.
    store = SupabaseStore(Settings())
    assert store.enabled is False
    assert asyncio.run(store.select("user_profiles")) == []
    assert asyncio.run(store.insert("audit_events", {"event_type": "x"})) == {}
    assert asyncio.run(store.upsert("procore_projects", {"id": "1"}, on_conflict="id")) == {}
    assert asyncio.run(store.get_or_create_user("a@b.com", "A")) is None


def test_enabled_gate_requires_service_role():
    assert SupabaseStore(Settings(supabase_url="https://x.supabase.co")).enabled is False
    assert SupabaseStore(Settings(supabase_url="https://x.supabase.co", supabase_service_role_key="k")).enabled is True

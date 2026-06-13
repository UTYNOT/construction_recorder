"""Where Procore tokens live.

Two backends, chosen at runtime:
- **env** (dev): the existing `.env` persistence in `procore_client`.
- **supabase** (deploy): encrypted `procore_connections` rows, keyed to an owner
  `user_profiles`/`auth.users` row.

This module owns only the Supabase path + the env↔supabase decision, so it can
import `supabase_store`/`crypto`/`config` without importing `procore_client`
(which imports this — keeping the dependency one-way).
"""
from __future__ import annotations

import time
from datetime import datetime, timezone
from typing import Any

from .config import Settings
from .crypto import TokenCipher
from .supabase_store import SupabaseStore


def use_supabase(settings: Settings) -> bool:
    """Persist to Supabase only when both the datastore and an encryption key are
    configured — otherwise tokens would land in plaintext, which the schema forbids."""
    return settings.supabase_enabled and bool(settings.token_enc_key)


def _iso(epoch: float) -> str:
    return datetime.fromtimestamp(epoch, tz=timezone.utc).isoformat()


def _parse_ts(value: str) -> float:
    try:
        return datetime.fromisoformat(value.replace("Z", "+00:00")).timestamp()
    except (ValueError, AttributeError):
        return 0.0


async def load_supabase_token(settings: Settings) -> Settings:
    """Hydrate `settings.procore_*` from the stored (encrypted) connection so the
    rest of the client is unchanged. Single-owner: newest connection wins."""
    store = SupabaseStore(settings)
    cipher = TokenCipher(settings.token_enc_key)
    rows = await store.select("procore_connections", order="updated_at.desc", limit=1)
    if not rows:
        return settings
    row = rows[0]
    access = cipher.decrypt(row.get("access_token_ciphertext") or "")
    if not access:
        return settings
    settings.procore_access_token = access
    refresh = cipher.decrypt(row.get("refresh_token_ciphertext") or "")
    if refresh:
        settings.procore_refresh_token = refresh
    if not settings.procore_company_id and row.get("procore_company_id"):
        settings.procore_company_id = str(row["procore_company_id"])
    if expires_at := row.get("token_expires_at"):
        # Make the existing expiry heuristic (acquired_at + expires_in) line up.
        settings.procore_token_acquired_at = max(0.0, _parse_ts(expires_at) - settings.procore_expires_in)
    return settings


async def persist_supabase_token(settings: Settings, payload: dict[str, Any], identity: dict[str, Any] | None) -> bool:
    """Write the token to `procore_connections` (encrypted). `identity` (from
    Procore `/me`) is present on connect and None on refresh. Returns False if it
    couldn't attach to a user — the caller then falls back to `.env`."""
    store = SupabaseStore(settings)
    cipher = TokenCipher(settings.token_enc_key)

    access = str(payload.get("access_token") or "")
    refresh = str(payload.get("refresh_token") or "")
    expires_in = int(payload.get("expires_in") or settings.procore_expires_in or 7200)
    created = float(payload.get("created_at") or time.time())

    token_fields: dict[str, Any] = {
        "token_expires_at": _iso(created + expires_in),
        "connection_state": "connected",
        "last_refresh_at": _iso(time.time()),
        "last_error": None,
    }
    if access:
        token_fields["access_token_ciphertext"] = cipher.encrypt(access)
    if refresh:
        token_fields["refresh_token_ciphertext"] = cipher.encrypt(refresh)

    if identity and identity.get("email"):
        user_id = await store.get_or_create_user(identity["email"], identity.get("display_name") or identity["email"])
        if not user_id:
            return False
        await store.upsert("user_profiles", {
            "id": user_id,
            "display_name": identity.get("display_name") or identity["email"],
            "email": identity["email"],
            "auth_provider": "procore",
            "procore_user_id": identity.get("procore_user_id"),
            "procore_company_id": identity.get("procore_company_id"),
            "procore_connection_state": "connected",
        }, on_conflict="id")
        await store.upsert("procore_connections", {
            **token_fields,
            "user_id": user_id,
            "procore_user_id": identity.get("procore_user_id") or "",
            "procore_company_id": identity.get("procore_company_id"),
        }, on_conflict="user_id,procore_user_id")
        return True

    # Refresh path: update the existing single-owner connection in place.
    rows = await store.select("procore_connections", order="updated_at.desc", limit=1)
    if not rows:
        return False
    await store.update("procore_connections", filters={"id": rows[0]["id"]}, patch=token_fields)
    return True


async def owner_user_id(settings: Settings) -> str | None:
    """The owner user the connection belongs to (for stamping records/audit)."""
    if not use_supabase(settings):
        return None
    rows = await SupabaseStore(settings).select("procore_connections", order="updated_at.desc", limit=1)
    return rows[0].get("user_id") if rows else None

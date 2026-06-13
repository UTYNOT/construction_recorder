"""Thin async Supabase client for the Obli backend.

Talks to PostgREST (`/rest/v1`) and the Auth admin API (`/auth/v1/admin`) with the
**service-role key** (bypasses RLS — correct for trusted backend writes; never
exposed to the app). Built on `httpx` (already a dep) so there's no heavy SDK.

Every method is a no-op / returns empty when `enabled` is false (no service-role
key), so local dev + tests run unchanged without Supabase.
"""
from __future__ import annotations

from typing import Any

import httpx

from .config import Settings


class SupabaseError(Exception):
    def __init__(self, status_code: int, message: str):
        super().__init__(message)
        self.status_code = status_code
        self.message = message


class SupabaseStore:
    def __init__(self, settings: Settings):
        self._url = settings.supabase_url.rstrip("/")
        self._key = settings.supabase_service_role_key
        self.enabled = settings.supabase_enabled

    # --- PostgREST -------------------------------------------------------

    def _rest_headers(self, extra: dict[str, str] | None = None) -> dict[str, str]:
        headers = {
            "apikey": self._key,
            "Authorization": f"Bearer {self._key}",
            "Content-Type": "application/json",
            "Accept": "application/json",
        }
        if extra:
            headers.update(extra)
        return headers

    async def _request(self, method: str, path: str, *, params=None, json_body=None, headers=None) -> Any:
        async with httpx.AsyncClient(timeout=30) as client:
            response = await client.request(
                method,
                f"{self._url}{path}",
                params=params,
                json=json_body,
                headers=self._rest_headers(headers),
            )
        if response.status_code >= 400:
            raise SupabaseError(response.status_code, response.text)
        if response.status_code == 204 or not response.content:
            return None
        return response.json()

    async def select(self, table: str, *, filters: dict[str, str] | None = None, order: str | None = None, limit: int | None = None) -> list[dict[str, Any]]:
        if not self.enabled:
            return []
        params: dict[str, str] = {}
        for key, value in (filters or {}).items():
            params[key] = f"eq.{value}"
        if order:
            params["order"] = order
        if limit is not None:
            params["limit"] = str(limit)
        result = await self._request("GET", f"/rest/v1/{table}", params=params)
        return result if isinstance(result, list) else []

    async def insert(self, table: str, row: dict[str, Any]) -> dict[str, Any]:
        if not self.enabled:
            return {}
        result = await self._request(
            "POST", f"/rest/v1/{table}", json_body=row,
            headers={"Prefer": "return=representation"},
        )
        return result[0] if isinstance(result, list) and result else {}

    async def upsert(self, table: str, row: dict[str, Any], *, on_conflict: str) -> dict[str, Any]:
        """Insert or merge on the `on_conflict` column(s)."""
        if not self.enabled:
            return {}
        result = await self._request(
            "POST", f"/rest/v1/{table}",
            params={"on_conflict": on_conflict},
            json_body=row,
            headers={"Prefer": "resolution=merge-duplicates,return=representation"},
        )
        return result[0] if isinstance(result, list) and result else {}

    async def update(self, table: str, *, filters: dict[str, str], patch: dict[str, Any]) -> None:
        if not self.enabled:
            return
        params = {key: f"eq.{value}" for key, value in filters.items()}
        await self._request("PATCH", f"/rest/v1/{table}", params=params, json_body=patch)

    # --- Auth admin ------------------------------------------------------

    async def get_or_create_user(self, email: str, display_name: str) -> str | None:
        """Idempotently resolve a Supabase Auth user id for `email`. Needed
        because `user_profiles.id` references `auth.users(id)`. Returns nil when
        Supabase is disabled."""
        if not self.enabled or not email:
            return None
        # Try to find an existing user first (admin list is paged; match by email).
        async with httpx.AsyncClient(timeout=30) as client:
            listing = await client.get(
                f"{self._url}/auth/v1/admin/users",
                params={"per_page": "200"},
                headers=self._rest_headers(),
            )
            if listing.status_code < 400:
                users = listing.json().get("users", []) if listing.content else []
                for user in users:
                    if (user.get("email") or "").lower() == email.lower():
                        return user.get("id")

            created = await client.post(
                f"{self._url}/auth/v1/admin/users",
                json={"email": email, "email_confirm": True, "user_metadata": {"display_name": display_name}},
                headers=self._rest_headers(),
            )
        if created.status_code < 400 and created.content:
            return created.json().get("id")
        return None

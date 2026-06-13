"""Envelope encryption for Procore tokens before they're written to Supabase.

The schema deliberately stores `*_ciphertext` (never plaintext). We use Fernet
(AES-128-CBC + HMAC) keyed off `OBLI_TOKEN_ENC_KEY`. When no key is set (local
dev), the cipher is a pass-through so the `.env` token path still works — the
Supabase datastore is gated on the key being present anyway.
"""
from __future__ import annotations

from cryptography.fernet import Fernet, InvalidToken


class TokenCipher:
    def __init__(self, key: str):
        self._fernet: Fernet | None = None
        if key:
            # A bad/short key here is a config error worth surfacing loudly.
            self._fernet = Fernet(key.encode())

    @property
    def enabled(self) -> bool:
        return self._fernet is not None

    def encrypt(self, plaintext: str) -> str:
        if not self._fernet or not plaintext:
            return plaintext
        return self._fernet.encrypt(plaintext.encode()).decode()

    def decrypt(self, ciphertext: str) -> str:
        if not self._fernet or not ciphertext:
            return ciphertext
        try:
            return self._fernet.decrypt(ciphertext.encode()).decode()
        except InvalidToken:
            # Wrong key or corrupted value — treat as "no usable token" rather
            # than crashing the request; the caller re-auths.
            return ""


def generate_key() -> str:
    """Helper for ops: a fresh Fernet key for OBLI_TOKEN_ENC_KEY."""
    return Fernet.generate_key().decode()

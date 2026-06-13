from obli_api.crypto import TokenCipher, generate_key


def test_encrypt_decrypt_roundtrip():
    cipher = TokenCipher(generate_key())
    assert cipher.enabled
    token = "procore-access-token-abc123"
    ciphertext = cipher.encrypt(token)
    assert ciphertext != token
    assert cipher.decrypt(ciphertext) == token


def test_passthrough_without_key():
    cipher = TokenCipher("")
    assert not cipher.enabled
    assert cipher.encrypt("x") == "x"
    assert cipher.decrypt("x") == "x"


def test_wrong_key_decrypts_to_empty_not_crash():
    a = TokenCipher(generate_key())
    b = TokenCipher(generate_key())
    assert b.decrypt(a.encrypt("secret")) == ""

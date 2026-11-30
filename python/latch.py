#!/usr/bin/env python3
"""Latch: offline unlock codes for a device.

The same steps as monkeyc/Latch.mc and js/latch.mjs; vectors.json holds the
answers all three must give. The key is not here: every app has its own
32-byte key, passed in.

    from latch import code_for, format_code
    format_code(code_for("K7Q2-M9XD", key))

As a command, with the key as 64 hex characters:

    LATCH_KEY=<hex> python3 python/latch.py K7Q2-M9XD
    python3 python/latch.py K7Q2-M9XD --key <hex>
"""
import hashlib
import hmac
import os
import sys

# Crockford base32: no I, L, O or U to mix up when typing a code.
ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"


def normalize(text):
    """Capitals, O read as 0, I and L as 1, anything outside the alphabet dropped."""
    out = ""
    for c in str(text).upper():
        c = {"O": "0", "I": "1", "L": "1"}.get(c, c)
        if c in ALPHABET:
            out += c
    return out


def base32(data, chars):
    """The first `chars` characters of `data` in base32, as monkeyc/Latch.mc does it."""
    out, acc, bits, i = "", 0, 0, 0
    while len(out) < chars:
        if bits < 5:
            acc = ((acc << 8) | data[i]) & 0xFFFF
            i += 1
            bits += 8
        out += ALPHABET[(acc >> (bits - 5)) & 0x1F]
        bits -= 5
    return out


def device_id_of(uid):
    """The device ID of a unique identifier, as shown: K7Q2-M9XD."""
    return format_device_id(base32(hashlib.sha256(str(uid).encode()).digest(), 8))


def code_for(device_id, key):
    """The 10-character unlock code of a device ID (any spelling) under an app's key."""
    if not isinstance(key, (bytes, bytearray)) or len(key) != 32:
        raise ValueError("the key must be 32 bytes")
    return base32(hmac.new(bytes(key), normalize(device_id).encode(), hashlib.sha256).digest(), 10)


def matches(typed, device_id, key):
    """Whether a code as typed unlocks the device with this ID."""
    return hmac.compare_digest(normalize(typed), code_for(device_id, key))


def format_code(code):
    return code[:5] + "-" + code[5:]


def format_device_id(device_id):
    return device_id[:4] + "-" + device_id[4:]


def main(argv):
    args = list(argv)
    key_hex = os.environ.get("LATCH_KEY", "")
    if "--key" in args:
        i = args.index("--key")
        key_hex = args[i + 1] if i + 1 < len(args) else ""
        del args[i : i + 2]
    if len(args) != 1 or not key_hex:
        sys.exit(__doc__)
    print(format_code(code_for(args[0], bytes.fromhex(key_hex))))


if __name__ == "__main__":
    main(sys.argv[1:])

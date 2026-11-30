// Latch: offline unlock codes for a device.
//
// The same steps as monkeyc/Latch.mc and python/latch.py; vectors.json holds
// the answers all three must give. The key is not here: every app has its own
// 32-byte key, passed in.
//
// The code is the HMAC-SHA256 of the normalized device ID under the app's key,
// its first 10 characters in Crockford base32, shown as XXXXX-XXXXX.
import { createHash, createHmac, timingSafeEqual } from "node:crypto";

// Crockford base32: no I, L, O or U to mix up when typing a code.
export const ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";

/** Capitals, O read as 0, I and L as 1, anything outside the alphabet dropped. */
export function normalize(text) {
  let out = "";
  for (let c of String(text ?? "").toUpperCase()) {
    if (c === "O") c = "0";
    else if (c === "I" || c === "L") c = "1";
    if (ALPHABET.includes(c)) out += c;
  }
  return out;
}

/** The first `chars` characters of `bytes` in base32, as monkeyc/Latch.mc does it. */
export function base32(bytes, chars) {
  let out = "";
  let acc = 0;
  let bits = 0;
  let i = 0;
  while (out.length < chars) {
    if (bits < 5) {
      acc = ((acc << 8) | bytes[i]) & 0xffff;
      i++;
      bits += 8;
    }
    out += ALPHABET[(acc >> (bits - 5)) & 0x1f];
    bits -= 5;
  }
  return out;
}

export const formatCode = (code) => `${code.slice(0, 5)}-${code.slice(5)}`;
export const formatDeviceId = (id) => `${id.slice(0, 4)}-${id.slice(4)}`;

/** The device ID of a unique identifier, as shown: K7Q2-M9XD. */
export function deviceIdOf(uid) {
  return formatDeviceId(base32(createHash("sha256").update(String(uid), "utf8").digest(), 8));
}

/** The 10-character unlock code of a device ID (any spelling) under an app's 32-byte key. */
export function codeFor(deviceId, key) {
  if (!key || key.length !== 32) throw new Error("the key must be 32 bytes");
  return base32(createHmac("sha256", key).update(normalize(deviceId), "utf8").digest(), 10);
}

/** Whether a code as typed unlocks the device with this ID. */
export function matches(typed, deviceId, key) {
  const a = Buffer.from(normalize(typed));
  const b = Buffer.from(codeFor(deviceId, key));
  return a.length === b.length && timingSafeEqual(a, b);
}

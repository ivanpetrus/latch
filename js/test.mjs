// npm test: the JS answers against vectors.json, the same as Python's for many
// device IDs, and the Monkey C tests carrying the same vectors.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { randomBytes } from "node:crypto";
import { readFileSync } from "node:fs";
import { test } from "node:test";

import { base32, codeFor, formatCode, matches, normalize, deviceIdOf } from "./latch.mjs";

const root = new URL("../", import.meta.url);
const vectors = JSON.parse(readFileSync(new URL("vectors.json", root), "utf8"));
const key = Buffer.from(vectors.key, "hex");

test("the key in vectors.json is the SHA-256 of keySource, a test key", async () => {
  const { createHash } = await import("node:crypto");
  assert.equal(createHash("sha256").update(vectors.keySource).digest("hex"), vectors.key);
});

test("codes", () => {
  for (const [id, code] of vectors.codes) assert.equal(formatCode(codeFor(id, key)), code, id);
});

test("any spelling of a device ID gives its code", () => {
  for (const [typed, id] of vectors.spellings) assert.equal(codeFor(typed, key), codeFor(id, key), typed);
});

test("device IDs from the unique identifier", () => {
  for (const [uid, id] of vectors.deviceIds) assert.equal(deviceIdOf(uid), id, uid);
});

test("a code as typed is accepted; another device's is not", () => {
  const [[id, code], [otherId]] = vectors.codes;
  assert.ok(matches(code, id, key));
  assert.ok(matches(code.toLowerCase().replace("-", " "), id, key));
  assert.ok(!matches(code, otherId, key));
  assert.ok(!matches("", id, key));
  assert.throws(() => codeFor(id, Buffer.alloc(16)), /32 bytes/);
});

test("normalize", () => {
  assert.equal(normalize(" t0ef-9pbp "), "T0EF9PBP");
  assert.equal(normalize("OIL u"), "011");
});

test("the same codes as python/latch.py", () => {
  const ids = Array.from({ length: 50 }, () => base32(randomBytes(8), 8));
  const script = `import sys; sys.path.insert(0, "python"); from latch import code_for, format_code
for w in sys.argv[2:]: print(format_code(code_for(w, bytes.fromhex(sys.argv[1]))))`;
  const fromPython = execFileSync("python3", ["-c", script, vectors.key, ...ids], { cwd: root, encoding: "utf8" })
    .trim()
    .split("\n");
  assert.deepEqual(fromPython, ids.map((id) => formatCode(codeFor(id, key))));
});

test("monkeyc/LatchTests.mc carries every vector", () => {
  const mc = readFileSync(new URL("monkeyc/LatchTests.mc", root), "utf8");
  const bytes = [...key].map((b) => `0x${b.toString(16).toUpperCase().padStart(2, "0")}`).join(", ");
  assert.ok(mc.includes(`[${bytes}]b`), "the test key");
  for (const [id, code] of vectors.codes) assert.ok(mc.includes(`["${id}", "${code.replace("-", "")}"]`), id);
  for (const [typed, id] of vectors.spellings) assert.ok(mc.includes(`["${typed}", "${id}"]`), typed);
  for (const [uid, id] of vectors.deviceIds) assert.ok(mc.includes(`["${uid}", "${id}"]`), uid);
});

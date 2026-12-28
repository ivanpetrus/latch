# latch

Offline unlock codes for devices. The device shows a short ID; whoever holds
the app's key makes a code for that ID; the device checks a typed code with no
network and no account.

The same steps in three languages, with one set of test vectors all of them
pass:

| Folder | Language |
|---|---|
| `monkeyc/` | Monkey C, built into the app from source |
| `js/` | JavaScript (Node 20+), the npm package `latch` |
| `python/` | Python 3.9+, a module and a command |
| `vectors.json` | the answers all three must give |

No real key is in this repository. Every app has its own 32-byte key and
passes it in, so a code for one app never unlocks another. The key in
`vectors.json` is a test key, the SHA-256 of the text next to it.

## How it works

1. **Device ID.** The SHA-256 of the device's unique identifier, its first 8
   characters in Crockford base32, shown as `K7Q2-M9XD`.
2. **Unlock code.** The HMAC-SHA256 of the device ID under the app's key, its
   first 10 characters in Crockford base32, shown as `XXXXX-XXXXX`.
3. **Typing.** Before comparing, both are normalized: capitals, O read as 0,
   I and L as 1, dashes, spaces and anything else dropped.

## Use

**Monkey C.** Add this repository as a submodule at `latch/` and the folder
to the sources in `monkey.jungle`:

```
base.sourcePath = source;latch/monkeyc
```

```
Latch.deviceId()                      // this device, "K7Q2-M9XD"
Latch.matches(typed, deviceId, KEY)   // whether a typed code unlocks it
Latch.codeFor(deviceId, KEY)          // "CZ8XRYZRC5"
```

`monkeyc/LatchTests.mc` runs with the app's own unit tests (`monkeyc -t`).

**JavaScript:**

```json
"dependencies": { "latch": "https://github.com/ivanpetrus/latch/archive/refs/tags/v1.0.0.tar.gz" }
```

```js
import { codeFor, formatCode } from "latch";
formatCode(codeFor("k7q2 m9xd", key)); // key: a 32-byte Buffer
```

**Python:**

```bash
LATCH_KEY=<64 hex> python3 python/latch.py K7Q2-M9XD
```

## Changing it

Devices already out there keep the code they were built with, so the steps
must not change for an app that is in use: its codes would stop working. A new
step is a new function, not a change to an old one.

1. Change all three languages and `vectors.json` together.
2. `npm test` (JavaScript, Python, and the vectors in `LatchTests.mc`), then
   the Monkey C tests in an app.
3. Tag a new version and move the apps to it.

## QR code (`LatchQr`)

A watch can show its unlock link as a QR code, so a phone camera opens the
buy page with the device ID already filled in. `monkeyc/LatchQr.mc` makes the
code on the watch (byte mode, level L, versions 1 to 4, mask 0) and draws a
ready unlock screen; `monkeyc/LatchQrView.mc` is the same screen as a view
for a settings menu. `python/latch_qr.py` is the same encoder, and
`python/test_latch_qr.py` checks it against the `qrcode` package and a
decoder (`pip install qrcode pillow zxing-cpp`); `LatchQrTests.mc` checks
the Monkey C one against it.

```
var qr = LatchQr.matrix("https://watch.ivora.life/face?id=" + Latch.normalize(Latch.deviceId()));
LatchQr.drawUnlock(dc, qr, LatchQr.timeText(), id, "$2.99");
LatchQr.drawDimmed(dc, LatchQr.timeText(), "TRIAL ENDED");   // always-on on AMOLED
WatchUi.pushView(new LatchQrView(url, id, "$2.99"), new WatchUi.BehaviorDelegate(), WatchUi.SLIDE_LEFT);
```

The unlock screen is for round watches: all of it is white and serves as the
quiet zone, so the code is as large as fits (290 px on a 454 px screen), with
the time above it and the ID and the price below. In always-on on AMOLED draw
`drawDimmed` instead: white would burn in.

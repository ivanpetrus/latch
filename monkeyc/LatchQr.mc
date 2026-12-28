import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

//! A QR code for a short text, made on the watch: byte mode, error
//! correction L, versions 1 to 4 (up to 78 bytes), mask 0. The same steps as
//! python/latch_qr.py, which test_latch_qr.py checks against the qrcode
//! package and a decoder; LatchQrTests.mc checks this one against it.
//!
//! An app shows its unlock link with the watch ID in it, so a phone camera
//! opens the checkout with the ID already filled in:
//!   var qr = LatchQr.matrix("https://watch.ivora.life/face?id=" + id);
//!   LatchQr.drawUnlock(dc, qr, LatchQr.timeText(), id, "$2.99");
//! in always-on on AMOLED, LatchQr.drawDimmed; from a settings menu, push a
//! LatchQrView.
module LatchQr {
    // Per version 1..4 at level L: data and error-correction codewords.
    const DATA = [19, 34, 55, 80] as Array<Number>;
    const ECC = [7, 10, 15, 20] as Array<Number>;

    //! The modules, row by row: size * size bytes, 1 for dark.
    function matrix(text as String) as ByteArray {
        var bytes = text.toUtf8Array();
        var n = bytes.size();
        var version = 1;
        while (version < 4 && DATA[version - 1] < n + 2) {
            version++;
        }
        var cap = DATA[version - 1];
        var words = codewords(bytes, cap, ECC[version - 1]);
        var size = 17 + 4 * version;
        var m = new [size * size]b;
        var fixed = new [size * size]b;

        // Finder patterns with their white separators.
        var corners = [[0, 0], [0, size - 7], [size - 7, 0]];
        for (var f = 0; f < 3; f++) {
            for (var r = -1; r < 8; r++) {
                for (var c = -1; c < 8; c++) {
                    var rr = corners[f][0] + r;
                    var cc = corners[f][1] + c;
                    if (rr >= 0 && rr < size && cc >= 0 && cc < size) {
                        var ring = max(abs(r - 3), abs(c - 3));
                        put(m, fixed, size, rr, cc, ring != 2 && ring != 4 ? 1 : 0);
                    }
                }
            }
        }
        // The one alignment pattern of versions 2 to 4.
        if (version > 1) {
            var a = size - 7;
            for (var r = -2; r < 3; r++) {
                for (var c = -2; c < 3; c++) {
                    put(m, fixed, size, a + r, a + c, max(abs(r), abs(c)) != 1 ? 1 : 0);
                }
            }
        }
        // Timing patterns.
        for (var i = 8; i < size - 8; i++) {
            put(m, fixed, size, 6, i, 1 - i % 2);
            put(m, fixed, size, i, 6, 1 - i % 2);
        }
        // Format information and the dark module.
        var fmt = formatBits();
        for (var i = 0; i < 15; i++) {
            var bit = (fmt >> i) & 1;
            if (i < 6) {
                put(m, fixed, size, i, 8, bit);
            } else if (i < 8) {
                put(m, fixed, size, i + 1, 8, bit);
            } else if (i == 8) {
                put(m, fixed, size, 8, 7, bit);
            } else {
                put(m, fixed, size, 8, 14 - i, bit);
            }
            if (i < 8) {
                put(m, fixed, size, 8, size - 1 - i, bit);
            } else {
                put(m, fixed, size, size - 15 + i, 8, bit);
            }
        }
        put(m, fixed, size, size - 8, 8, 1);

        // Data, two columns at a time from the bottom right, zigzagging,
        // with mask 0 (flip where row + column is even).
        var total = words.size() * 8;
        var k = 0;
        var col = size - 1;
        var upward = true;
        while (col > 0) {
            if (col == 6) {
                col--;
            }
            for (var j = 0; j < size; j++) {
                var r = upward ? size - 1 - j : j;
                for (var d = 0; d < 2; d++) {
                    var c = col - d;
                    var at = r * size + c;
                    if (fixed[at] == 0) {
                        var v = 0;
                        if (k < total) {
                            v = (words[k / 8] >> (7 - k % 8)) & 1;
                        }
                        k++;
                        if ((r + c) % 2 == 0) {
                            v = v ^ 1;
                        }
                        m[at] = v;
                    }
                }
            }
            upward = !upward;
            col -= 2;
        }
        return m;
    }

    //! The side of a matrix in modules.
    function sizeOf(m as ByteArray) as Number {
        var size = 21;
        while (size * size < m.size()) {
            size += 4;
        }
        return size;
    }

    //! The unlock screen of a round watch: all of it is white and serves as
    //! the quiet zone, so the code is as large as the screen allows. The time
    //! is above the code, the watch ID and the price below.
    //! Not for always-on on AMOLED, white would burn in: see drawDimmed.
    function drawUnlock(dc as Graphics.Dc, m as ByteArray, time as String, id as String, price as String) as Void {
        var w = dc.getWidth();
        var size = sizeOf(m);
        var unit = unitFor(w, size);
        var gap = (w - size * unit) / 2;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_WHITE);
        dc.clear();
        draw(dc, m, gap, gap, unit);
        // The texts take what the code leaves, in 76ths of it.
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        drawLine(dc, gap - gap * 14 / 76, font(gap * 30 / 76, Graphics.FONT_SMALL), time);
        var small = font(gap * 20 / 76, Graphics.FONT_TINY);
        drawLine(dc, w - gap + gap * 30 / 76, small, id);
        drawLine(dc, w - gap + gap * 57 / 76, small, price);
    }

    //! The unlock screen in always-on on AMOLED: no code, only the time and
    //! the title, dim on black.
    function drawDimmed(dc as Graphics.Dc, time as String, title as String) as Void {
        var x = dc.getWidth() / 2;
        var y = dc.getHeight() / 2;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(0x808080, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - dc.getFontHeight(Graphics.FONT_MEDIUM), Graphics.FONT_MEDIUM, time,
            Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(x, y + 4, Graphics.FONT_XTINY, title, Graphics.TEXT_JUSTIFY_CENTER);
    }

    //! The largest module, in pixels, of a code of size modules on a round
    //! screen w wide: the code's corners stay QUIET modules off the edge.
    function unitFor(w as Number, size as Number) as Number {
        return (w / 2.0f / (size * 0.7071f + QUIET)).toNumber();
    }

    //! A bold font with digits this many pixels high (0.608 of a Roboto
    //! line), or the fallback on a watch without vector fonts.
    function font(digits as Number, fallback as Graphics.FontType) as Graphics.FontType {
        if (Graphics has :getVectorFont) {
            var f = Graphics.getVectorFont({
                :face => ["RobotoCondensedBold", "RobotoBold", "BionicBold"] as Array<String>,
                :size => Math.round(digits / 0.608f).toNumber()
            });
            if (f != null) {
                return f;
            }
        }
        return fallback;
    }

    //! A centred line of text by its baseline.
    function drawLine(dc as Graphics.Dc, y as Number, f as Graphics.FontType, text as String) as Void {
        dc.drawText(dc.getWidth() / 2, y - Graphics.getFontAscent(f), f, text, Graphics.TEXT_JUSTIFY_CENTER);
    }

    const QUIET = 2;

    //! The time now, as the watch is set: 18:45 or 6:45.
    function timeText() as String {
        var clock = System.getClockTime();
        var hour = clock.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12 == 0 ? 12 : hour % 12;
        }
        return hour.toString() + ":" + clock.min.format("%02d");
    }

    //! Draws the code with its top-left module at (x, y), each module unit
    //! pixels, on a white square with a quiet zone of QUIET modules around
    //! it (so the square starts at x - QUIET * unit).
    function draw(dc as Graphics.Dc, m as ByteArray, x as Number, y as Number, unit as Number) as Void {
        var size = sizeOf(m);
        var q = QUIET * unit;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_WHITE);
        dc.fillRoundedRectangle(x - q, y - q, size * unit + 2 * q, size * unit + 2 * q, unit);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        for (var r = 0; r < size; r++) {
            var c = 0;
            while (c < size) {
                if (m[r * size + c] == 0) {
                    c++;
                    continue;
                }
                var start = c;
                while (c < size && m[r * size + c] != 0) {
                    c++;
                }
                dc.fillRectangle(x + start * unit, y + r * unit, (c - start) * unit, unit);
            }
        }
    }

    function put(m as ByteArray, fixed as ByteArray, size as Number, r as Number, c as Number, v as Number) as Void {
        m[r * size + c] = v;
        fixed[r * size + c] = 1;
    }

    function abs(v as Number) as Number {
        return v < 0 ? -v : v;
    }

    function max(a as Number, b as Number) as Number {
        return a > b ? a : b;
    }

    //! Mode, length, the bytes, terminator and padding, then the
    //! error-correction codewords.
    function codewords(bytes as Array<Number>, cap as Number, ecc as Number) as Array<Number> {
        var words = new Array<Number>[cap + ecc];
        for (var i = 0; i < words.size(); i++) {
            words[i] = 0;
        }
        var n = bytes.size();
        if (n > cap - 2) {
            n = cap - 2;
        }
        // 0100 (byte mode), then the 8-bit length, then the bytes: each word
        // after the first carries the low half of one byte and the high
        // half of the next.
        words[0] = 0x40 | (n >> 4);
        var prev = n;
        for (var i = 0; i < n; i++) {
            words[i + 1] = ((prev & 0x0F) << 4) | (bytes[i] >> 4);
            prev = bytes[i];
        }
        // The last low half, then the 4-bit terminator (zeros).
        words[n + 1] = (prev & 0x0F) << 4;
        var pad = 0xEC;
        for (var i = n + 2; i < cap; i++) {
            words[i] = pad;
            pad = pad == 0xEC ? 0x11 : 0xEC;
        }
        // Reed-Solomon over GF(256), polynomial 0x11D.
        var exp = new Array<Number>[512];
        var log = new Array<Number>[256];
        var x = 1;
        for (var i = 0; i < 255; i++) {
            exp[i] = x;
            log[x] = i;
            x = x << 1;
            if ((x & 0x100) != 0) {
                x = x ^ 0x11D;
            }
        }
        for (var i = 255; i < 512; i++) {
            exp[i] = exp[i - 255];
        }
        log[0] = 0;
        var gen = new Array<Number>[ecc + 1];
        gen[0] = 1;
        for (var i = 1; i <= ecc; i++) {
            gen[i] = 0;
        }
        for (var i = 0; i < ecc; i++) {
            for (var j = i + 1; j > 0; j--) {
                var g = gen[j - 1];
                if (g != 0) {
                    gen[j] = gen[j] ^ exp[log[g] + i];
                }
            }
        }
        for (var i = 0; i < cap; i++) {
            var f = words[i] ^ words[cap];
            for (var j = 0; j < ecc - 1; j++) {
                words[cap + j] = words[cap + j + 1];
            }
            words[cap + ecc - 1] = 0;
            if (f != 0) {
                for (var j = 0; j < ecc; j++) {
                    if (gen[j + 1] != 0) {
                        words[cap + j] = words[cap + j] ^ exp[log[gen[j + 1]] + log[f]];
                    }
                }
            }
        }
        return words;
    }

    //! Level L (01) and mask 0, with their BCH bits, XOR 0x5412.
    function formatBits() as Number {
        var data = 0x08;
        var rem = data << 10;
        for (var i = 14; i > 9; i--) {
            if ((rem & (1 << i)) != 0) {
                rem = rem ^ (0x537 << (i - 10));
            }
        }
        return ((data << 10) | rem) ^ 0x5412;
    }
}

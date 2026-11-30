import Toybox.Cryptography;
import Toybox.Lang;
import Toybox.StringUtil;
import Toybox.System;

//! Latch: offline unlock codes for a device.
//!
//! The device shows a short ID; whoever holds the app's key makes the code
//! for that ID; the device checks a typed code with no network. The same
//! steps as js/latch.mjs and python/latch.py; vectors.json holds the answers
//! all three must give, and LatchTests.mc checks them here. The key is not in
//! this library: every app keeps its own 32-byte key and passes it in, so a
//! code for one app never unlocks another.
//!
//! An app takes this folder into its build with its monkey.jungle:
//!   base.sourcePath = source;latch/monkeyc
module Latch {
    // Crockford base32: no I, L, O or U to mix up when typing a code.
    const ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";

    //! This device's ID, as shown: K7Q2-M9XD.
    function deviceId() as String {
        var uid = System.getDeviceSettings().uniqueIdentifier;
        return deviceIdOf(uid != null ? uid as String : "unknown");
    }

    //! The device ID of a unique identifier: eight characters of its SHA-256.
    function deviceIdOf(uid as String) as String {
        var hash = new Cryptography.Hash({ :algorithm => Cryptography.HASH_SHA256 });
        hash.update(bytesOf(uid));
        var id = base32(hash.digest(), 8);
        return id.substring(0, 4) + "-" + id.substring(4, 8);
    }

    //! The unlock code of a device ID under an app's key: ten characters of
    //! its HMAC-SHA256.
    function codeFor(deviceId as String, key as ByteArray) as String {
        var mac = new Cryptography.HashBasedMessageAuthenticationCode({
            :algorithm => Cryptography.HASH_SHA256, :key => key });
        mac.update(bytesOf(normalize(deviceId)));
        return base32(mac.digest(), 10);
    }

    //! Whether a code as typed unlocks the device with this ID.
    function matches(typed as String, deviceId as String, key as ByteArray) as Boolean {
        return normalize(typed).equals(codeFor(deviceId, key));
    }

    //! A code as typed, made comparable: capitals, no dashes or spaces, and
    //! the letters that look like digits read as those digits.
    function normalize(text as String) as String {
        var upper = text.toUpper();
        var out = "";
        for (var i = 0; i < upper.length(); i++) {
            var c = upper.substring(i, i + 1) as String;
            if (c.equals("O")) {
                c = "0";
            } else if (c.equals("I") || c.equals("L")) {
                c = "1";
            }
            if (ALPHABET.find(c) != null) {
                out += c;
            }
        }
        return out;
    }

    function bytesOf(text as String) as ByteArray {
        return StringUtil.convertEncodedString(text, {
            :fromRepresentation => StringUtil.REPRESENTATION_STRING_PLAIN_TEXT,
            :toRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY }) as ByteArray;
    }

    //! The first chars characters of bytes in base32.
    function base32(bytes as ByteArray, chars as Number) as String {
        var out = "";
        var acc = 0;
        var bits = 0;
        var i = 0;
        while (out.length() < chars) {
            if (bits < 5) {
                acc = ((acc << 8) | bytes[i]) & 0xFFFF;
                i++;
                bits += 8;
            }
            var idx = (acc >> (bits - 5)) & 0x1F;
            bits -= 5;
            out += ALPHABET.substring(idx, idx + 1);
        }
        return out;
    }
}

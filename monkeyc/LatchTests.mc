import Toybox.Lang;
import Toybox.Test;

// Latch in Monkey C against vectors.json (js/test.mjs checks that every
// vector is here). They run with the app's own unit tests (monkeyc -t). The
// key is the test key of vectors.json, not a real one.

(:test)
module LatchTests {
    const KEY = [0xA1, 0x23, 0x5D, 0x85, 0xB6, 0xC5, 0xEA, 0x76, 0x11, 0xB1, 0x5F, 0xEC, 0xC0, 0x1D, 0x8B, 0x73, 0x69, 0x48, 0x92, 0x8B, 0xF9, 0xE2, 0xC5, 0xB8, 0x68, 0xDC, 0x0E, 0x41, 0xF9, 0x77, 0x4E, 0xD3]b;
}

(:test)
function testLatchCodes(logger as Test.Logger) as Boolean {
    var cases = [
        ["T0EF-9PBP", "CZ8XRYZRC5"],
        ["K7Q2-M9XD", "76FC3ZG15W"],
        ["0000-0000", "KDTEE760YD"],
        ["ZZZZ-ZZZZ", "Y3Q25MG0PN"],
        ["AB12-CD34", "800D2S597T"],
        ["9X3H-QM7R", "G9YKRZ2E8J"],
    ] as Array<Array<String>>;
    for (var i = 0; i < cases.size(); i++) {
        Test.assertEqual(Latch.codeFor(cases[i][0], LatchTests.KEY), cases[i][1]);
    }
    return true;
}

(:test)
function testLatchSpellings(logger as Test.Logger) as Boolean {
    var cases = [
        ["t0ef9pbp", "T0EF-9PBP"],
        [" TOEF 9PBP ", "T0EF-9PBP"],
        ["oooo-oooo", "0000-0000"],
        ["k7q2_m9xd", "K7Q2-M9XD"],
    ] as Array<Array<String>>;
    for (var i = 0; i < cases.size(); i++) {
        Test.assertEqual(Latch.codeFor(cases[i][0], LatchTests.KEY), Latch.codeFor(cases[i][1], LatchTests.KEY));
    }
    return true;
}

(:test)
function testLatchDeviceIds(logger as Test.Logger) as Boolean {
    var cases = [
        ["unknown", "P8X6-N11S"],
        ["0123456789abcdef0123456789abcdef01234567", "VTW7-ZAYH"],
        ["a1b2c3d4-e5f6-4711-8000-123456789abc", "5VJX-TGF3"],
    ] as Array<Array<String>>;
    for (var i = 0; i < cases.size(); i++) {
        Test.assertEqual(Latch.deviceIdOf(cases[i][0]), cases[i][1]);
    }
    return true;
}

(:test)
function testLatchMatches(logger as Test.Logger) as Boolean {
    // Lower case, dashes, spaces, and O / I / L typed for 0 / 1 / 1.
    Test.assert(Latch.matches("cz8xr yzrc5", "T0EF-9PBP", LatchTests.KEY));
    Test.assert(Latch.matches("CZ8XR-YZRC5", "t0ef-9pbp", LatchTests.KEY));
    Test.assert(!Latch.matches("CZ8XR-YZRC5", "K7Q2-M9XD", LatchTests.KEY));
    Test.assert(!Latch.matches("", "T0EF-9PBP", LatchTests.KEY));
    Test.assertEqual(Latch.normalize(" t0ef-9pbp "), "T0EF9PBP");
    Test.assertEqual(Latch.normalize("OIL u"), "011");
    return true;
}

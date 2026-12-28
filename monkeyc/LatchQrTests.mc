import Toybox.Lang;
import Toybox.Test;

// LatchQr against python/latch_qr.py (itself checked against the qrcode
// package and a decoder): each row as a number, the leftmost module highest.

(:test)
function testLatchQr(logger as Test.Logger) as Boolean {
    var cases = [
        ["https://watch.ivora.life/hawkridge?id=K7Q2M9XD", [
            0x1FC9667F, 0x1047F741, 0x175D555D, 0x174E045D, 0x1744A65D, 0x1048FE41, 0x1FD5557F, 0x1DDF00,
            0x1DF62FC4, 0x80601C9, 0x258C927, 0x15B2FDA2, 0x1F41DB4B, 0x133D0C9, 0x1E5F849B, 0x112DDACA,
            0xC719EB, 0x4AED9CD, 0x177D5533, 0xC8FFC2A, 0x1049D9F0, 0x1BDD17, 0x1FD9CB5B, 0x1056AD1B,
            0x175639F2, 0x17431137, 0x175C1EB9, 0x1052CF12, 0x1FD6CB3B]],
        ["hello", [
            0x1FCB7F, 0x104E41, 0x175B5D, 0x174A5D, 0x17455D, 0x104141, 0x1FD57F, 0x1B00, 0x1DFEC4,
            0xFB843, 0xFD11F, 0x60042, 0x16D50, 0x1AA7, 0x1FDEE7, 0x105FB0, 0x175EE3, 0x174466,
            0x175D15, 0x105852, 0x1FD563]],
    ];
    for (var i = 0; i < cases.size(); i++) {
        var m = LatchQr.matrix(cases[i][0] as String);
        var rows = cases[i][1] as Array<Number>;
        var size = LatchQr.sizeOf(m);
        Test.assertEqual(size, rows.size());
        for (var r = 0; r < size; r++) {
            var row = 0;
            for (var c = 0; c < size; c++) {
                row = (row << 1) | m[r * size + c];
            }
            Test.assertEqualMessage(row, rows[r], "row " + r + " of " + cases[i][0]);
        }
    }
    return true;
}

(:test)
function testLatchQrFillsTheScreen(logger as Test.Logger) as Boolean {
    // A round screen's width and the module of a 29-module code (a face's
    // unlock link) on it.
    var cases = [[260, 5], [390, 8], [416, 9], [454, 10], [466, 10]];
    for (var i = 0; i < cases.size(); i++) {
        Test.assertEqual(LatchQr.unitFor(cases[i][0], 29), cases[i][1]);
    }
    return true;
}

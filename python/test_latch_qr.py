"""Checks latch_qr against the qrcode package (same version, level and mask
must give the same modules) and, when zxing-cpp is installed, decodes it.

    python3 python/test_latch_qr.py     # needs: pip install qrcode pillow [zxing-cpp]
"""
import random
import string

import qrcode

import latch_qr

ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"


def reference(text, version):
    qr = qrcode.QRCode(version=version, error_correction=qrcode.constants.ERROR_CORRECT_L,
                       mask_pattern=latch_qr.MASK, border=0)
    qr.add_data(qrcode.util.QRData(text.encode("utf-8"), mode=qrcode.util.MODE_8BIT_BYTE))
    qr.make(fit=False)
    return [[1 if v else 0 for v in row] for row in qr.get_matrix()]


def decode(m):
    try:
        import zxingcpp
        from PIL import Image
    except ImportError:
        return None
    scale, quiet = 8, 4
    n = len(m)
    img = Image.new("L", ((n + 2 * quiet) * scale,) * 2, 255)
    for r in range(n):
        for c in range(n):
            if m[r][c]:
                for y in range((r + quiet) * scale, (r + quiet + 1) * scale):
                    for x in range((c + quiet) * scale, (c + quiet + 1) * scale):
                        img.putpixel((x, y), 0)
    found = zxingcpp.read_barcodes(img)
    return found[0].text if found else ""


def main():
    rnd = random.Random(7)
    texts = ["A", "hello", "https://watch.ivora.life/highmere?id=K7Q2M9XD"]
    for slug in ["highmere", "hawkridge", "hillshade", "hawkstrike"]:
        for _ in range(5):
            wid = "".join(rnd.choice(ALPHABET) for _ in range(8))
            texts.append(f"https://watch.ivora.life/{slug}?id={wid}")
    texts.append("x" * 78)
    for t in texts:
        m = latch_qr.matrix(t)
        version = (len(m) - 17) // 4
        assert m == reference(t, version), t
        got = decode(m)
        assert got is None or got == t, (t, got)
    print(f"{len(texts)} QR codes match qrcode" + ("" if decode([[0]]) is None else " and decode"))


if __name__ == "__main__":
    main()

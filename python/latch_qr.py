"""A QR code for a short text: byte mode, error correction L, versions 1 to 4,
mask 0. The same steps as monkeyc/LatchQr.mc, kept small so a watch can make
the code for its own unlock link; test_latch_qr.py checks both against the
qrcode package and a decoder.

    matrix("https://watch.ivora.life/hawkridge?id=K7Q2M9XD")  # list of rows of 0/1
"""

# Per version 1..4 at level L: data codewords and error-correction codewords
# (one block each).
DATA = [19, 34, 55, 80]
ECC = [7, 10, 15, 20]
MASK = 0


def _gf_tables():
    exp, log = [0] * 512, [0] * 256
    x = 1
    for i in range(255):
        exp[i] = x
        log[x] = i
        x <<= 1
        if x & 0x100:
            x ^= 0x11D
    for i in range(255, 512):
        exp[i] = exp[i - 255]
    return exp, log


EXP, LOG = _gf_tables()


def _ecc(data, n):
    # Generator polynomial (x - a^0)...(x - a^(n-1)), highest term first.
    gen = [1]
    for i in range(n):
        nxt = [0] * (len(gen) + 1)
        for j, g in enumerate(gen):
            nxt[j] ^= g
            if g:
                nxt[j + 1] ^= EXP[LOG[g] + i]
        gen = nxt
    rem = [0] * n
    for d in data:
        f = d ^ rem[0]
        rem = rem[1:] + [0]
        if f:
            for j in range(n):
                if gen[j + 1]:
                    rem[j] ^= EXP[LOG[gen[j + 1]] + LOG[f]]
    return rem


def _codewords(text):
    data = list(text.encode("utf-8"))
    version = next((v for v in range(1, 5) if DATA[v - 1] >= len(data) + 2), None)
    if version is None:
        raise ValueError("text too long for a version 4-L QR code")
    cap = DATA[version - 1]
    bits = [0, 1, 0, 0] + [(len(data) >> (7 - i)) & 1 for i in range(8)]
    for b in data:
        bits += [(b >> (7 - i)) & 1 for i in range(8)]
    bits += [0] * min(4, cap * 8 - len(bits))
    bits += [0] * (-len(bits) % 8)
    words = [int("".join(map(str, bits[i:i + 8])), 2) for i in range(0, len(bits), 8)]
    pad = 0xEC
    while len(words) < cap:
        words.append(pad)
        pad ^= 0xEC ^ 0x11
    return version, words + _ecc(words, ECC[version - 1])


def _format_bits():
    data = (0b01 << 3) | MASK  # level L, mask
    rem = data << 10
    for i in range(14, 9, -1):
        if rem & (1 << i):
            rem ^= 0x537 << (i - 10)
    return ((data << 10) | rem) ^ 0x5412


def matrix(text):
    version, words = _codewords(text)
    size = 17 + 4 * version
    m = [[0] * size for _ in range(size)]
    fixed = [[False] * size for _ in range(size)]

    def put(r, c, v):
        m[r][c] = v
        fixed[r][c] = True

    # Finder patterns with their white separators.
    for fr, fc in ((0, 0), (0, size - 7), (size - 7, 0)):
        for r in range(-1, 8):
            for c in range(-1, 8):
                rr, cc = fr + r, fc + c
                if 0 <= rr < size and 0 <= cc < size:
                    ring = max(abs(r - 3), abs(c - 3))
                    put(rr, cc, 1 if ring != 2 and ring != 4 else 0)
    # The one alignment pattern of versions 2 to 4.
    if version > 1:
        a = size - 7
        for r in range(-2, 3):
            for c in range(-2, 3):
                put(a + r, a + c, 1 if max(abs(r), abs(c)) != 1 else 0)
    # Timing patterns.
    for i in range(8, size - 8):
        put(6, i, 1 - i % 2)
        put(i, 6, 1 - i % 2)
    # Format information (bit 0 is the lowest) and the dark module.
    fmt = _format_bits()
    for i in range(15):
        bit = (fmt >> i) & 1
        # Around the top-left finder.
        if i < 6:
            put(i, 8, bit)
        elif i < 8:
            put(i + 1, 8, bit)
        elif i == 8:
            put(8, 7, bit)
        else:
            put(8, 14 - i, bit)
        # The copy split between the other two finders.
        if i < 8:
            put(8, size - 1 - i, bit)
        else:
            put(size - 15 + i, 8, bit)
    put(size - 8, 8, 1)

    # Data, two columns at a time from the bottom right, zigzagging.
    bits = [(w >> (7 - i)) & 1 for w in words for i in range(8)]
    k = 0
    col = size - 1
    upward = True
    while col > 0:
        if col == 6:
            col -= 1
        for n in range(size):
            r = size - 1 - n if upward else n
            for c in (col, col - 1):
                if not fixed[r][c]:
                    v = bits[k] if k < len(bits) else 0
                    k += 1
                    if (r + c) % 2 == 0:  # mask 0
                        v ^= 1
                    m[r][c] = v
        upward = not upward
        col -= 2
    return m

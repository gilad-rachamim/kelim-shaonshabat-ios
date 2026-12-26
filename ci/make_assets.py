"""Builds the three alarm sounds (29 s, Linear PCM) and the app icon. Run: python ci/make_assets.py"""
import math, struct, wave
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
RATE, SECONDS = 22050, 29.0


def tone(buf, start, freq, length, amp, decay, partials=((1, 1.0),)):
    for i in range(int(length * RATE)):
        n = int(start * RATE) + i
        if n >= len(buf):
            return
        t = i / RATE
        env = min(1.0, t / 0.01) * math.exp(-t * decay) * min(1.0, (length - t) / 0.03)
        buf[n] += amp * env * sum(w * math.sin(2 * math.pi * freq * k * t) for k, w in partials)


def bells(buf):
    notes = (523.25, 659.25, 783.99, 1046.5)
    for block in range(12):
        for j, f in enumerate(notes):
            tone(buf, block * 2.4 + j * 0.32, f, 1.4, 1.0, 2.6, ((1, 1), (2.76, .35), (5.4, .12)))


def birds(buf):
    for block in range(20):
        base = block * 1.45
        for j in range(4):
            for i in range(int(0.11 * RATE)):
                n = int((base + j * 0.17) * RATE) + i
                if n < len(buf):
                    t = i / RATE
                    f = 2200 + 9000 * t + (j % 2) * 400
                    buf[n] += math.sin(math.pi * t / 0.11) * math.sin(2 * math.pi * f * t)


def classic(buf):
    for block in range(29):
        for j in range(4):
            tone(buf, block + j * 0.18, 988 if j % 2 == 0 else 1319, 0.14, 1.0, 1.0, ((1, 1), (3, .3)))


def write(name, fill):
    buf = [0.0] * int(SECONDS * RATE)
    fill(buf)
    peak = max(abs(x) for x in buf)
    total = len(buf)
    out = bytearray()
    for n, x in enumerate(buf):
        t = n / RATE
        ramp = 0.35 + 0.65 * min(1.0, t / 8)        # gets louder during the first 8 seconds
        fade = min(1.0, (total - n) / (RATE * 0.5))
        out += struct.pack("<h", int(x / peak * ramp * fade * 31000))
    with wave.open(str(ROOT / "Sources/Sounds" / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(bytes(out))


def icon():
    S = 2048
    im = Image.new("RGB", (S, S))
    d = ImageDraw.Draw(im)
    top, bottom = (33, 22, 84), (245, 112, 40)
    for y in range(S):
        k = y / S
        d.line([(0, y), (S, y)], fill=tuple(int(a + (b - a) * k) for a, b in zip(top, bottom)))
    white, deep, peach = (255, 255, 255), (33, 22, 84), (255, 170, 90)
    for x in (560, 1488):                                   # bells
        d.ellipse([x - 210, 300, x + 210, 720], fill=white)
    for x0, x1 in ((640, 520), (1408, 1528)):               # legs
        d.line([(x0, 1600), (x1, 1780)], fill=white, width=110)
        d.ellipse([x1 - 55, 1725, x1 + 55, 1835], fill=white)
    d.ellipse([344, 424, 1704, 1784], fill=deep)
    d.ellipse([404, 484, 1644, 1724], fill=white)
    d.pieslice([534, 614, 1514, 1594], -90, 90, fill=peach)  # half a minute
    d.line([(1024, 1104), (1024, 670)], fill=deep, width=66)
    d.line([(1024, 1104), (1024, 1540)], fill=deep, width=66)
    d.ellipse([949, 1029, 1099, 1179], fill=deep)
    im.resize((1024, 1024), Image.LANCZOS).save(ROOT / "Assets.xcassets/AppIcon.appiconset/icon.png")


for n, f in (("bells", bells), ("birds", birds), ("classic", classic)):
    write(n, f)
icon()
print("ok")

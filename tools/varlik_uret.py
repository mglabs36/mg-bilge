#!/usr/bin/env python3
"""design/bilge-ikon.svg dosyasından App Icon setini, renkleri ve ses efektlerini üretir.

Gerekenler: rsvg-convert (macOS: brew install librsvg). Sesler hiçbir kayıt kullanılmadan hesaplanır:
bağlamayı andıran telli çalgı sesi (Karplus-Strong yöntemi).
"""
import array, json, math, pathlib, random, shutil, subprocess, wave

ROOT = pathlib.Path(__file__).resolve().parent.parent
SVG = ROOT / "design/bilge-ikon.svg"
ASSETS = ROOT / "Bilge/Resources/Assets.xcassets"
SOUNDS = ROOT / "Bilge/Resources/Sounds"
INFO = {"info": {"author": "xcode", "version": 1}}


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def icons():
    folder = ASSETS / "AppIcon.appiconset"
    shutil.rmtree(folder, ignore_errors=True)
    folder.mkdir(parents=True)
    spec = [("iphone", s, x) for s, xs in ((20, (2, 3)), (29, (2, 3)), (40, (2, 3)), (60, (2, 3))) for x in xs]
    spec += [("ipad", s, x) for s, xs in ((20, (1, 2)), (29, (1, 2)), (40, (1, 2)), (76, (1, 2)), (83.5, (2,))) for x in xs]
    spec += [("ios-marketing", 1024, 1)]
    images = []
    for idiom, size, scale in spec:
        px = int(size * scale)
        name = f"ikon-{px}.png"
        if not (folder / name).exists():
            subprocess.run(["rsvg-convert", "-w", str(px), "-h", str(px), str(SVG), "-o", str(folder / name)], check=True)
            # App Store kuralı: ikonda saydamlık kanalı olmamalı
            if shutil.which("convert"):
                subprocess.run(["convert", str(folder / name), "-alpha", "off", f"PNG24:{folder / name}"], check=True)
        images.append(dict(idiom=idiom, size=f"{size:g}x{size:g}", scale=f"{scale}x", filename=name))
    write_json(folder / "Contents.json", {"images": images, **INFO})

    # Uygulama içinde: SVG'nin bulanık gölgeleri Xcode'da çizilmediği için PNG kullanılır, SVG kaynak olarak pakete girer.
    logo = ASSETS / "BilgeIkon.imageset"
    shutil.rmtree(logo, ignore_errors=True)
    logo.mkdir(parents=True)
    subprocess.run(["rsvg-convert", "-w", "360", str(SVG), "-o", str(logo / "bilge-ikon.png")], check=True)
    write_json(logo / "Contents.json", {"images": [{"idiom": "universal", "filename": "bilge-ikon.png"}], **INFO})
    shutil.copy(SVG, ROOT / "Bilge/Resources/bilge-ikon.svg")


COLORS = {  # ad: (açık, koyu)
    "Zemin": ("E4DED1", "0F0D0D"), "ZeminUstu": ("14100F", "EFE9DC"), "ZeminSoluk": ("5A5348", "A79F92"),
    "Yuzey": ("F4F0E6", "D9D2C3"), "Cizgi": ("C9C0AE", "B5AC9B"),
    "Murekkep": ("14100F", "14100F"), "Soluk": ("5A5348", "4F493F"),
    "Ana": ("B01218", "E8383E"), "AnaUstu": ("FFFFFF", "FFFFFF"),
    "Dogru": ("1F6B3A", "1F6B3A"), "Kehribar": ("C4161C", "C4161C"), "KehribarUstu": ("FFFFFF", "FFFFFF"),
    "KehribarAlt": ("7D0C10", "7D0C10"), "Mercan": ("B01218", "B01218"),
}


def colors():
    for old in ASSETS.glob("*.colorset"):
        shutil.rmtree(old)

    def entry(hexa, dark=False):
        c = {"idiom": "universal", "color": {"color-space": "srgb", "components": {
            **{k: f"0x{hexa[i:i + 2]}" for k, i in (("red", 0), ("green", 2), ("blue", 4))}, "alpha": "1.000"}}}
        if dark:
            c["appearances"] = [{"appearance": "luminosity", "value": "dark"}]
        return c
    write_json(ASSETS / "Contents.json", INFO)
    for name, (light, dark) in {**COLORS, "AccentColor": COLORS["Ana"]}.items():
        write_json(ASSETS / f"{name}.colorset/Contents.json", {"colors": [entry(light), entry(dark, True)], **INFO})


RATE = 44_100
NOTE = {"re4": 293.66, "la4": 440.0, "si4": 493.88, "re5": 587.33, "mi5": 659.26, "fa#5": 739.99, "la5": 880.0, "re6": 1174.66}


def pluck(freq, seconds, volume, damping=0.996):
    rng = random.Random(int(freq))
    n = int(RATE / freq)
    ring = [rng.uniform(-1, 1) for _ in range(n)]
    ring = [(ring[i] + ring[i - 1]) / 2 for i in range(n)]
    out = []
    for i in range(int(RATE * seconds)):
        v = ring[i % n]
        ring[i % n] = damping * (v + ring[(i + 1) % n]) / 2
        out.append(v * volume)
    return out


def save(name, notes, length):
    """notes: (başlangıç sn, nota, süre, ses)"""
    mix = [0.0] * int(RATE * length)
    for start, note, seconds, volume in notes:
        o = int(start * RATE)
        for i, v in enumerate(pluck(NOTE[note], seconds, volume)):
            if o + i < len(mix):
                mix[o + i] += v
    peak = max(map(abs, mix)) or 1
    gain = 0.7 * max(n[3] for n in notes) / peak
    fade = int(RATE * 0.03)
    data = array.array("h", (int(32767 * gain * v * min(1, (len(mix) - i) / fade)) for i, v in enumerate(mix)))
    SOUNDS.mkdir(parents=True, exist_ok=True)
    with wave.open(str(SOUNDS / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(data.tobytes())


def sounds():
    save("dokunus", [(0, "la4", 0.12, 0.35)], 0.12)
    save("dogru", [(0, "re5", 0.4, 0.7), (0.08, "la5", 0.4, 0.7)], 0.5)
    save("bonus", [(0, "la5", 0.3, 0.6), (0.06, "re6", 0.4, 0.7)], 0.5)
    save("yanlis", [(0, "re4", 0.25, 0.5)], 0.28)
    save("kazandin", [(0, "re5", 0.6, 0.7), (0.12, "fa#5", 0.6, 0.7), (0.24, "la5", 0.6, 0.7), (0.36, "re6", 0.9, 0.8)], 1.3)
    save("seviye", [(0, "la4", 0.6, 0.7), (0.1, "re5", 0.6, 0.7), (0.2, "mi5", 0.6, 0.7), (0.3, "fa#5", 0.6, 0.7),
                    (0.45, "la5", 1.0, 0.8), (0.45, "re6", 1.0, 0.8)], 1.6)


if __name__ == "__main__":
    icons(); colors(); sounds()
    print("Varlıklar hazır")

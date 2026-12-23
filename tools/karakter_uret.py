#!/usr/bin/env python3
"""design/karakter/*.svg çizimlerinden oyunun hareketli karakter katmanlarını ve uygulama simgesini üretir.

Kahramanlar (ata, hatun) parçalara ayrılır: pelerin, kol, govde, kalkan, bas. Her kuşam renkleri değiştirir.
Düşmanlar iki kare olarak çizilir: sakin ve darbe. Gereken: rsvg-convert.
"""
import copy, json, pathlib, shutil, subprocess, sys, xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "design/karakter"
OUT = ROOT / "Bilge/Resources/Assets.xcassets/Karakter"
NS = "{http://www.w3.org/2000/svg}"
ET.register_namespace("", NS[1:-1])
PARTS = ["pelerin", "kol", "govde", "kalkan", "bas"]
MOODS = ["sakin", "sevinc", "uzgun", "kirp"]

# kuşam: kumaş, metal, metal gölge, pelerin, pelerin gölge, kalkan yüzü, taş, tuğ
SKINS = {
    "bozkir": ("#1F8A86", "#F4B63A", "#C97F1B", "#D8452F", "#9E2A24", "#16605F", "#E8493A", "#E8493A"),
    "gece": ("#38407F", "#B9C6DC", "#7F8FAE", "#1E2450", "#12163A", "#2C3570", "#6FD3FF", "#6FD3FF"),
    "orman": ("#4F7F3A", "#D9A441", "#A06C1E", "#2E5A34", "#1C3D24", "#3C6A2F", "#8FE36B", "#F2E3B0"),
    "ates": ("#A8301F", "#FF9A2E", "#C95A10", "#4A1A22", "#2C0E16", "#7C1F1A", "#FFD84A", "#FFD84A"),
    "buz": ("#4FA9C9", "#E9F6FC", "#A9CBDD", "#2F6FA3", "#1E4B75", "#2F86AE", "#C5F1FF", "#FFFFFF"),
    "altin": ("#7A3FA0", "#FFD34D", "#D89A1C", "#FFF1C9", "#E3C67E", "#5B2A80", "#FF5DA2", "#FF5DA2"),
}
KEYS = ["KUMAS", "METAL", "METAL_K", "PELERIN", "PELERIN_K", "KALKAN", "TAS", "TUG"]

EYES = {
    "sakin": '<ellipse class="o" cx="312" cy="358" rx="37" ry="41" fill="#fff"/><ellipse class="o" cx="488" cy="358" rx="37" ry="41" fill="#fff"/>'
             '<circle cx="321" cy="362" r="22" fill="#2B1720"/><circle cx="479" cy="362" r="22" fill="#2B1720"/><circle cx="329" cy="353" r="8" fill="#fff"/><circle cx="487" cy="353" r="8" fill="#fff"/>',
    "sevinc": '<path class="t" style="stroke-width:16" d="M276 372 C290 330 334 330 348 372 M452 372 C466 330 510 330 524 372"/>',
    "uzgun": '<ellipse class="o" cx="312" cy="364" rx="35" ry="32" fill="#fff"/><ellipse class="o" cx="488" cy="364" rx="35" ry="32" fill="#fff"/>'
             '<circle cx="314" cy="376" r="18" fill="#2B1720"/><circle cx="486" cy="376" r="18" fill="#2B1720"/>',
    "kirp": '<path class="t" style="stroke-width:16" d="M276 362 C294 378 330 378 348 362 M452 362 C470 378 506 378 524 362"/>',
}


def brows(mood, fill):
    if mood == "uzgun":
        return f'<path class="o" fill="{fill}" d="M250 342 C276 304 326 288 364 300 C344 322 296 330 266 358 Z M550 342 C524 304 474 288 436 300 C456 322 504 330 534 358 Z"/>'
    lift = -14 if mood == "sevinc" else 0
    return (f'<path class="o" fill="{fill}" transform="translate(0 {lift})" d="M244 322 C262 286 334 288 372 326 C336 324 292 324 260 344 Z '
            f'M556 322 C538 286 466 288 428 326 C464 324 508 324 540 344 Z"/>')


def mouth(hero, mood):
    if hero == "hatun":
        return {"sevinc": '<path class="o" fill="#8E1F2B" d="M352 452 C380 462 420 462 448 452 C444 494 356 494 352 452 Z"/>',
                "uzgun": '<path class="t" d="M366 474 C386 456 414 456 434 474"/>'}.get(mood, '<path class="t" d="M362 456 C384 474 416 474 438 456"/>')
    return ""


def load(hero, skin, mood):
    text = (SRC / f"{hero}.svg").read_text(encoding="utf-8")
    for key, value in zip(KEYS, SKINS[skin]):
        text = text.replace("{{%s}}" % key, value)
    face = EYES[mood] + brows(mood, "#FFFDF8" if hero == "ata" else "#5A2A1C") + mouth(hero, mood)
    return ET.fromstring(text.replace("{{YUZ}}", face))


def only(tree, ids):
    tree = copy.deepcopy(tree)
    for g in list(tree):
        if g.tag == NS + "g" and g.get("id") not in ids:
            tree.remove(g)
    return ET.tostring(tree)


def png(svg, path, width):
    path.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["rsvg-convert", "-w", str(width), "-o", str(path)], input=svg, check=True)


def imageset(name, svg, width):
    folder = OUT / f"{name}.imageset"
    png(svg, folder / f"{name}.png", width)
    (folder / "Contents.json").write_text(json.dumps({"images": [{"idiom": "universal", "filename": f"{name}.png"}],
                                                      "info": {"author": "xcode", "version": 1}}, indent=1))


def main():
    shutil.rmtree(OUT, ignore_errors=True)
    OUT.mkdir(parents=True)
    (OUT / "Contents.json").write_text(json.dumps({"info": {"author": "xcode", "version": 1}}))
    for hero in ("ata", "hatun"):
        for skin in SKINS:
            calm = load(hero, skin, "sakin")
            for part in PARTS[:-1]:
                imageset(f"{hero}-{skin}-{part}", only(calm, [part]), 520)
            for mood in MOODS:
                imageset(f"{hero}-{skin}-bas-{mood}", only(load(hero, skin, mood), ["bas"]), 520)
    for path in sorted(SRC.glob("d-*.svg")):
        tree = ET.fromstring(path.read_text(encoding="utf-8"))
        for state in ("sakin", "darbe"):
            imageset(f"{path.stem}-{state}", only(tree, ["govde", state]), 560)


if __name__ == "__main__":
    if len(sys.argv) == 5:  # deneme: karakter kuşam ifade çıktı
        png(only(load(*sys.argv[1:4]), PARTS), pathlib.Path(sys.argv[4]), 460)
    else:
        main()

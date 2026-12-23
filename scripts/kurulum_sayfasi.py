#!/usr/bin/env python3
"""Safari'den tek dokunuşla kurulum sayfasını üretir (GitHub Pages, gh-pages dalı).

Kullanım: kurulum_sayfasi.py <sürüm> <çıktı klasörü>
IPA, herkese açık `v<sürüm>` sürümünden indirilir.
"""
import json, pathlib, plistlib, shutil, sys
from urllib.parse import quote

ROOT = pathlib.Path(__file__).resolve().parent.parent
REPO = "mglabs36/mg-bilge"
SITE = "https://mglabs36.github.io/mg-bilge"

PAGE = """<!DOCTYPE html>
<html lang="tr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex">
<title>Bilge'yi yükle</title>
<link rel="icon" href="ikon.svg">
<link rel="apple-touch-icon" href="ikon.png">
<style>
:root{--zemin:#e9f4f0;--murekkep:#0b3130;--soluk:#486964;--altin:#ffb92e;--ustu:#3a2300}
@media(prefers-color-scheme:dark){:root{--zemin:#06201f;--murekkep:#f2fbf7;--soluk:#a6c9c1;--altin:#ffb92e;--ustu:#3a2300}}
*{box-sizing:border-box}
body{margin:0;min-height:100vh;min-height:100dvh;display:grid;place-items:center;background:var(--zemin);color:var(--murekkep);font:17px/1.5 ui-rounded,-apple-system,system-ui,sans-serif}
main{width:100%;max-width:380px;padding:32px 24px;text-align:center}
img{width:128px;height:128px;border-radius:29px}
h1{font-size:36px;line-height:1.1;margin:20px 0 4px}
p{margin:0;color:var(--soluk)}
a{display:block;margin:28px 0;padding:17px;border-radius:16px;background:var(--altin);color:var(--ustu);font-size:19px;font-weight:700;text-decoration:none}
a:active{opacity:.8}
a:focus-visible{outline:3px solid var(--murekkep);outline-offset:3px}
ol{margin:0;padding-left:22px;text-align:left;color:var(--soluk);font-size:15px}
li{margin:6px 0}
</style>
</head>
<body>
<main>
<img src="ikon.svg" alt="">
<h1>Bilge</h1>
<p>Türkçe kelime oyunu, sürüm @SURUM@</p>
<a href="@BAGLANTI@">Yükle</a>
<ol>
<li>Bu sayfayı iPhone'da Safari ile aç.</li>
<li>Yükle'ye dokun, çıkan soruyu onayla.</li>
<li>Ana ekrana dön, kurulum orada görünür.</li>
</ol>
</main>
</body>
</html>
"""


def main():
    version, out = sys.argv[1], pathlib.Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    asset = lambda kind, url, **extra: dict(kind=kind, url=url, **extra)
    manifest = {"items": [{
        "assets": [asset("software-package", f"https://github.com/{REPO}/releases/download/v{version}/Bilge.ipa"),
                   asset("display-image", f"{SITE}/ikon.png", **{"needs-shine": False})],
        "metadata": {"bundle-identifier": "com.mglabs.bilge", "bundle-version": version, "kind": "software", "title": "Bilge"}}]}
    with open(out / "manifest.plist", "wb") as f:
        plistlib.dump(manifest, f)
    link = "itms-services://?action=download-manifest&amp;url=" + quote(f"{SITE}/manifest.plist?v={version}", safe="")
    (out / "index.html").write_text(PAGE.replace("@SURUM@", version).replace("@BAGLANTI@", link), encoding="utf-8")
    notes = [line.strip() for line in (ROOT / "YENILIKLER.txt").read_text(encoding="utf-8").splitlines() if line.strip()]
    (out / "surum.json").write_text(json.dumps({"version": version, "notes": notes}, ensure_ascii=False), encoding="utf-8")
    (out / ".nojekyll").write_text("")
    shutil.copy(ROOT / "design/bilge-ikon.svg", out / "ikon.svg")
    shutil.copy(ROOT / "Bilge/Resources/Assets.xcassets/AppIcon.appiconset/ikon-180.png", out / "ikon.png")


if __name__ == "__main__":
    main()

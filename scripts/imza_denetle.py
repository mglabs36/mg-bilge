#!/usr/bin/env python3
"""İmzalı IPA'yı denetler: imza geçerli mi, Ad Hoc profili bütün telefonları içeriyor mu. UDID yazdırmaz.

Kullanım: imza_denetle.py <ipa> <uygulama kimliği>
"""
import glob, os, plistlib, re, subprocess, sys, tempfile

ipa, bundle_id = sys.argv[1:3]
with tempfile.TemporaryDirectory() as tmp:
    subprocess.run(["unzip", "-q", ipa, "-d", tmp], check=True)
    app = glob.glob(tmp + "/Payload/*.app")[0]
    subprocess.run(["codesign", "--verify", "--deep", "--strict", app], check=True)
    info = plistlib.load(open(app + "/Info.plist", "rb"))
    run = lambda *a: plistlib.loads(subprocess.run(a, capture_output=True, check=True).stdout)
    profile = run("security", "cms", "-D", "-i", app + "/embedded.mobileprovision")
    rights = run("codesign", "-d", "--entitlements", "-", "--xml", app)

wanted = {u.upper() for u in re.split(r"[\s,;]+", os.environ["DEVICE_UDID"].strip())}
devices = {u.upper() for u in profile.get("ProvisionedDevices", [])}
checks = {
    "uygulama kimliği doğru": info["CFBundleIdentifier"] == bundle_id,
    "profil bu uygulamaya ait": profile["Entitlements"]["application-identifier"].endswith("." + bundle_id),
    "telefonların hepsi profilde": wanted <= devices,
    "dağıtım imzası (hata ayıklama kapalı)": not rights.get("get-task-allow", False),
    "profil Ad Hoc": not profile.get("ProvisionsAllDevices", False) and bool(devices),
}
print(f"Bilge {info['CFBundleShortVersionString']} ({info['CFBundleVersion']}), en düşük iOS {info['MinimumOSVersion']}, "
      f"profildeki telefon: {len(devices)}, profil bitişi: {profile['ExpirationDate']:%d.%m.%Y}")
for name, ok in checks.items():
    print("tamam" if ok else "HATA ", name)
sys.exit(0 if all(checks.values()) else 1)

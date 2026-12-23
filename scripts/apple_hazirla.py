#!/usr/bin/env python3
"""İmzadan önce Apple hesabını hazırlar: telefonları ve uygulama kimliğini kaydeder.

Kullanım: apple_hazirla.py <yazılacak .p8 yolu> <uygulama kimliği>
Gizli değerler ortamdan okunur (ASC_KEY_P8, ASC_KEY_ID, ASC_ISSUER_ID, DEVICE_UDID) ve ekrana yazılmaz.
DEVICE_UDID birden çok telefon içerebilir (boşluk, virgül ya da satırla ayrılmış).
Son satırda yalnızca takım kimliğini standart çıktıya yazar; açıklamalar hata akışına gider.
"""
import base64, json, os, re, subprocess, sys, textwrap, time, urllib.error, urllib.parse, urllib.request

SECRETS = ("ASC_KEY_P8", "ASC_KEY_ID", "ASC_ISSUER_ID", "DEVICE_UDID")


def note(text):
    print(text, file=sys.stderr)


def b64(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def write_key(path):
    """Telefonda kopyalarken bozulan tire ve satır sonlarını düzeltip anahtarı yalnızca bu kullanıcıya açık yazar."""
    body = re.sub(r"(BEGIN|END) PRIVATE KEY", " ", os.environ["ASC_KEY_P8"], flags=re.I)
    body = re.sub(r"[^A-Za-z0-9+/=]", "", body)
    with open(os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f:
        f.write("-----BEGIN PRIVATE KEY-----\n" + "\n".join(textwrap.wrap(body, 64)) + "\n-----END PRIVATE KEY-----\n")
    if subprocess.run(["openssl", "pkey", "-in", path, "-noout"], capture_output=True).returncode:
        sys.exit("ASC_KEY_P8 geçerli bir anahtar değil; .p8 dosyasının tamamı yapıştırılmalı.")


def make_token(key_path):
    now = int(time.time())
    head = b64(json.dumps({"alg": "ES256", "kid": os.environ["ASC_KEY_ID"].strip(), "typ": "JWT"}).encode())
    claims = b64(json.dumps({"iss": os.environ["ASC_ISSUER_ID"].strip(), "iat": now, "exp": now + 600,
                             "aud": "appstoreconnect-v1"}).encode())
    der = subprocess.run(["openssl", "dgst", "-sha256", "-sign", key_path], input=f"{head}.{claims}".encode(),
                         capture_output=True, check=True).stdout
    # DER (SEQUENCE { r, s }) -> 64 baytlık ham imza
    n = der[3]
    raw = b"".join(int.from_bytes(x, "big").to_bytes(32, "big") for x in (der[4:4 + n], der[6 + n:]))
    return f"{head}.{claims}.{b64(raw)}"


class Apple:
    def __init__(self, token):
        self.token = token

    def call(self, method, path, data=None):
        req = urllib.request.Request("https://api.appstoreconnect.apple.com/v1/" + path, method=method,
                                     data=json.dumps({"data": data}).encode() if data else None,
                                     headers={"Authorization": "Bearer " + self.token, "Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                return json.load(r)["data"]
        except urllib.error.HTTPError as e:
            try:
                why = "; ".join(f"{x.get('code')}: {x.get('detail')}" for x in json.load(e)["errors"])
            except Exception:
                why = ""
            for udid in re.split(r"[\s,;]+", os.environ["DEVICE_UDID"].strip()):
                why = why.replace(udid, "***")
            sys.exit(f"Apple isteği reddetti ({method} {path.split('?')[0]}, {e.code}) {why}")

    def register_devices(self):
        known = {d["attributes"]["udid"].upper(): d["attributes"]["status"] for d in self.call("GET", "devices?limit=200")}
        for i, udid in enumerate(re.split(r"[\s,;]+", os.environ["DEVICE_UDID"].strip()), 1):
            if not re.fullmatch(r"[0-9A-Fa-f]{8}-[0-9A-Fa-f]{16}|[0-9A-Fa-f]{40}", udid):
                sys.exit(f"DEVICE_UDID içindeki {i}. kod geçerli bir UDID değil.")
            status = known.get(udid.upper())
            if status is None:
                status = self.call("POST", "devices", {"type": "devices", "attributes": {
                    "name": f"iPhone {i}", "platform": "IOS", "udid": udid}})["attributes"]["status"]
                note(f"{i}. telefon kaydedildi: {status}")
            else:
                note(f"{i}. telefon zaten kayıtlı: {status}")

    def team_for(self, bundle_id):
        query = "bundleIds?limit=200&filter%5Bidentifier%5D=" + urllib.parse.quote(bundle_id)
        app = next((b for b in self.call("GET", query) if b["attributes"]["identifier"] == bundle_id), None)
        if app is None:
            app = self.call("POST", "bundleIds", {"type": "bundleIds", "attributes": {
                "identifier": bundle_id, "name": "MG Bilge", "platform": "IOS"}})
            note("Uygulama kimliği oluşturuldu: " + bundle_id)
        return app["attributes"]["seedId"]


def main():
    key_path, bundle_id = sys.argv[1:3]
    missing = [n for n in SECRETS if not os.environ.get(n, "").strip()]
    if missing:
        sys.exit("Eksik secret: " + ", ".join(missing))
    write_key(key_path)
    apple = Apple(make_token(key_path))
    apple.register_devices()
    print(apple.team_for(bundle_id))


if __name__ == "__main__":
    main()

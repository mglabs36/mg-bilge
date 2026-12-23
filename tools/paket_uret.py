#!/usr/bin/env python3
"""kaynak/paketler/*.tsv dosyalarından indirilebilir paketleri ve content/manifest.json dosyasını üretir.

Yeni paket: kaynak/paketler/<kimlik>.tsv ekle, betiği çalıştır, main dalına gönder.
İçeriği değişen paketin sürümü kendiliğinden artar; değişmeyenlere dokunulmaz.

Satır biçimi (ilk satır: "# başlık | SF simgesi | açıklama"):
  T|seviye|tür|kelime|tanım    D|seviye|deyim ya da atasözü|anlam    E|eş|anlamlı    Z|zıt|anlamlı
"""
import collections, hashlib, json, re, sys
from kelime_uret import ALPHABET, HERE

CONTENT = HERE.parent / "content"
KINDS = {"isim", "fiil", "sifat", "zarf"}
# Listenin başında duracaklar; kalanı ada göre sıralanır.
FIRST = ["atasozleri", "organ-deyimleri", "gok-deniz", "hayvanlar", "tarih", "mutfak", "guvenlik"]


def fail(path, no, why):
    sys.exit(f"{path.name}:{no}: {why}")


def parse(path):
    lines = path.read_text(encoding="utf-8").splitlines()
    title, symbol, summary = (p.strip() for p in lines[0].lstrip("# ").split("|"))
    meanings, idioms, synonyms, antonyms, seen = [], [], [], [], set()
    for no, line in enumerate(lines[1:], 2):
        if not line.strip():
            continue
        kind, *p = (x.strip() for x in line.split("|"))
        if len(p) != {"T": 4, "D": 3, "E": 2, "Z": 2}.get(kind) or not all(p):
            fail(path, no, "biçim hatalı: " + line)
        if kind in "TD":
            if p[0] not in "123":
                fail(path, no, "seviye 1-3 olmalı")
            key = p[2] if kind == "T" else p[1]
            if key in seen:
                fail(path, no, "yineleniyor: " + key)
            seen.add(key)
        if kind == "T":
            level, category, word, text = p
            if category not in KINDS or re.search(rf"\b{re.escape(word)}\b", text.lower()):
                fail(path, no, "tür yanlış ya da tanım kelimeyi içeriyor: " + word)
            meanings.append(dict(word=word, category=category, level=int(level), text=text))
        elif kind == "D":
            idioms.append(dict(phrase=p[1], level=int(p[0]), meaning=p[2]))
        else:
            (synonyms if kind == "E" else antonyms).append(dict(a=p[0], b=p[1]))

    playable = lambda w: re.fullmatch(f"[{ALPHABET}]{{3,10}}", w)
    groups = collections.defaultdict(set)
    known = set()
    for m in meanings:
        if playable(m["word"]):
            groups[m["category"], m["level"]].add(m["word"])
            known.add(m["word"])
    if not meanings and not idioms:  # yalnızca eş/zıt anlam içeren paket
        for word in {w for q in synonyms + antonyms for w in q.values()} - known:
            if playable(word):
                groups["fiil" if re.search("m[ae]k$", word) else "isim", 2].add(word)
    words = [dict(category=c, level=l, words=" ".join(sorted(w))) for (c, l), w in sorted(groups.items())]
    count = len(meanings) + len(idioms) + len(synonyms) + len(antonyms)
    body = dict(title=title, symbol=symbol, words=words, meanings=meanings, idioms=idioms, synonyms=synonyms, antonyms=antonyms)
    return title, symbol, summary, count, body


def encode(pack_id, version, body):
    return (json.dumps(dict(schema=1, id=pack_id, version=version, **body), ensure_ascii=False, indent=1) + "\n").encode()


def main():
    manifest_path = CONTENT / "manifest.json"
    old = {p["id"]: p for p in json.loads(manifest_path.read_text(encoding="utf-8"))["packs"]} if manifest_path.exists() else {}
    paths = sorted((HERE / "kaynak/paketler").glob("*.tsv"),
                   key=lambda p: (FIRST.index(p.stem) if p.stem in FIRST else len(FIRST), p.stem))
    entries, total = [], 0
    for path in paths:
        title, symbol, summary, count, body = parse(path)
        version = old.get(path.stem, {}).get("version", 1)
        data = encode(path.stem, version, body)
        if path.stem in old and hashlib.sha256(data).hexdigest() != old[path.stem]["sha256"]:
            version += 1
            data = encode(path.stem, version, body)
        name = f"packs/{path.stem}-{version}.json"
        (CONTENT / "packs").mkdir(parents=True, exist_ok=True)
        (CONTENT / name).write_bytes(data)
        entries.append(dict(id=path.stem, version=version, title=title, summary=summary, symbol=symbol, items=count, file=name,
                            bytes=len(data), sha256=hashlib.sha256(data).hexdigest(), minAppVersion="1.0.0"))
        total += count
    # Bir önceki sürüm, listeyi önbellekten okuyan telefonlar için bir süre daha durur.
    keep = {f"{e['id']}-{v}.json" for e in entries for v in (e["version"], e["version"] - 1)}
    for f in (CONTENT / "packs").glob("*.json"):
        if f.name not in keep:
            f.unlink()
    manifest_path.write_text(json.dumps(dict(schema=1, packs=entries), ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"{len(entries)} paket, {total} içerik, {sum(e['bytes'] for e in entries) // 1024} KB")


if __name__ == "__main__":
    main()

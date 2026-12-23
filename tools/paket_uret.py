#!/usr/bin/env python3
"""Uzaktan indirilen içerik paketlerini ve content/manifest.json dosyasını üretir.

Yeni paket eklemek için: kaynak/ içine tanimlar-<ad>.tsv, deyimler-<ad>.tsv, es-<ad>.tsv, zit-<ad>.tsv koy,
PACKS listesine ekle, betiği çalıştır ve main dalına gönder. Var olan paketi değiştirince sürümünü artır.
"""
import collections, hashlib, json, re
from kelime_uret import ALPHABET, HERE, content_tables

PACKS = [
    dict(id="gok-deniz", suffix="-gok", version=1, title="Gök ve Deniz",
         summary="Uzay, denizcilik ve hava üzerine yeni tanımlar, deyimler ve kelimeler."),
]
CONTENT = HERE.parent / "content"


def build(p):
    meanings, idioms, synonyms, antonyms = content_tables(p["suffix"])
    groups = collections.defaultdict(list)
    for m in meanings:
        if re.fullmatch(f"[{ALPHABET}]{{3,10}}", m["word"]):
            groups[m["category"], m["level"]].append(m["word"])
    words = [dict(category=c, level=l, words=" ".join(sorted(w))) for (c, l), w in sorted(groups.items())]
    pack = dict(schema=1, id=p["id"], version=p["version"], title=p["title"], words=words, meanings=meanings,
                idioms=idioms, synonyms=synonyms, antonyms=antonyms)
    data = (json.dumps(pack, ensure_ascii=False, indent=1) + "\n").encode()
    name = f"packs/{p['id']}-{p['version']}.json"
    (CONTENT / name).parent.mkdir(parents=True, exist_ok=True)
    (CONTENT / name).write_bytes(data)
    return dict(id=p["id"], version=p["version"], title=p["title"], summary=p["summary"], file=name, bytes=len(data),
                sha256=hashlib.sha256(data).hexdigest(), minAppVersion="1.0.0")


manifest = dict(schema=1, packs=[build(p) for p in PACKS])
(CONTENT / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(json.dumps(manifest, ensure_ascii=False, indent=1))

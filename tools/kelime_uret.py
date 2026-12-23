#!/usr/bin/env python3
"""Bilge'nin temel içerik paketini (Bilge/Resources/temel.json) üretir.

Girdiler (depoya konmaz, kaynakları VERI-LISANSI.md'de):
  --sozluk  zemberek-nlp master-dictionary.dict   (Apache 2.0)  -> kelimeler ve türleri
  --siklik  FrequencyWords 2018/tr/tr_full.txt    (CC BY-SA 4.0) -> zorluk seviyesi
El yazımı içerik: kaynak/*.tsv (tanımlar, deyimler, eş ve zıt anlamlılar), kaynak/engelli.txt

Zorluk, kelimenin günlük dildeki kullanım sıklığından gelir: her tür kendi içinde
üç eşit parçaya bölünür; en sık kullanılanlar kolay, en seyrekler zordur.
"""
import argparse, collections, json, pathlib, re, sys

HERE = pathlib.Path(__file__).resolve().parent
ALPHABET = "abcçdefgğhıijklmnoöprsştuüvyz"
PLAYABLE = re.compile(f"^[{ALPHABET}]{{3,10}}$")
SKIP_TAGS = re.compile(r"Vulgar|ImplicitPlural|CompoundP|Dup|Interj|NoSuffix|P:(Punc|Num|Pron|Det|Conj|Postp|Ques)")
CATEGORY = {"Verb": "fiil", "Adj": "sifat", "Adv": "zarf", "Noun": "isim"}
MIN_COUNT = {"fiil": 10, "sifat": 110, "zarf": 110, "isim": 110}
MIN_ACCEPTED = 3
RUDE_STEMS = ("amcı", "amın", "sik", "göt", "bok", "piç", "ibne", "taşa", "yarr", "sıç", "puşt", "kaşa", "mem", "döl")


def lower_tr(s):
    return s.replace("İ", "i").replace("I", "ı").lower()


def read_tsv(name, columns):
    rows = []
    for no, line in enumerate((HERE / "kaynak" / name).read_text(encoding="utf-8").splitlines(), 1):
        if not line.strip() or line.startswith("#"):
            continue
        parts = [p.strip() for p in line.split("|")]
        if len(parts) != columns or not all(parts):
            sys.exit(f"{name}:{no}: {columns} sütun bekleniyordu: {line}")
        rows.append(parts)
    return rows


def main_kind(word, kinds, adjectives):
    """Birden çok türü olan kelimede (anahtar, maymun...) öğretici olan ana türü seçer."""
    if word in adjectives:
        return "Adj"
    if "Noun" in kinds and "Adj" in kinds and not re.search(r"(l[ıiuü]|s[ıiuü]z|sal|sel)$", word):
        return "Noun"
    return next((k for k in ("Verb", "Adj", "Adv", "Noun") if k in kinds), None)


def guess_category(word, kinds, adjectives):
    fallback = "Verb" if re.search("m[ae]k$", word) else "Noun"
    return CATEGORY[main_kind(word, kinds, adjectives) or fallback]


def content_tables(suffix=""):
    """El yazımı tabloları paket biçimine çevirir."""
    meanings = [dict(word=w, category=c, level=int(l), text=t) for l, c, w, t in read_tsv(f"tanimlar{suffix}.tsv", 4)]
    idioms = [dict(phrase=p, level=int(l), meaning=m) for l, p, m in read_tsv(f"deyimler{suffix}.tsv", 3)]
    pairs = {k: [dict(a=a, b=b) for a, b in read_tsv(f"{k}{suffix}.tsv", 2)] for k in ("es", "zit")}
    for label, items in (("tanım", [m["word"] for m in meanings]), ("deyim", [i["phrase"] for i in idioms])):
        twice = [w for w, n in collections.Counter(items).items() if n > 1]
        if twice:
            sys.exit(f"Yinelenen {label}: {twice}")
    leaks = [m["word"] for m in meanings if re.search(rf"\b{re.escape(m['word'])}", m["text"].lower())]
    if leaks:
        sys.exit(f"Tanımın içinde kelimenin kendisi geçiyor: {leaks}")
    return meanings, idioms, pairs["es"], pairs["zit"]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--sozluk", required=True)
    ap.add_argument("--siklik", required=True)
    ap.add_argument("--cikti", default=str(HERE.parent / "Bilge/Resources/temel.json"))
    ap.add_argument("--surum", type=int, default=1)
    a = ap.parse_args()

    freq = collections.Counter()
    for line in open(a.siklik, encoding="utf-8"):
        p = line.split()
        if len(p) == 2:
            freq[lower_tr(p[0])] += int(p[1])

    blocked, blocked_parts = set(), []
    for w in (HERE / "kaynak/engelli.txt").read_text(encoding="utf-8").split():
        blocked_parts.append(w[1:]) if w[0] == "*" else blocked.add(w)
    is_blocked = lambda w: w in blocked or any(p in w for p in blocked_parts)

    kinds, skipped = collections.defaultdict(set), set()
    for line in open(a.sozluk, encoding="utf-8"):
        line = line.strip()
        if not line or line[0] == "#":
            continue
        w = line.split()[0]
        tags = line[len(w):]
        if "Vulgar" in tags:
            blocked.add(w)
        if SKIP_TAGS.search(tags):
            skipped.add(w)
        if PLAYABLE.match(w):
            m = re.search(r"P:\s*([A-Za-z]+)", tags)
            kinds[w].add(m.group(1) if m else ("Verb" if re.search("m[ae]k$", w) else "Noun"))

    meanings, idioms, synonyms, antonyms = content_tables()
    adjectives = set((HERE / "kaynak/sifat.txt").read_text(encoding="utf-8").split())
    # Zemberek türemiş kelimeleri (yaşlı, mutluluk...) ayrıca listelemez; el yazımı içerikte geçenler eklenir.
    hand_written = {w for p in synonyms + antonyms for w in p.values()} | adjectives
    forced = {w: guess_category(w, kinds.get(w, ()), adjectives) for w in hand_written if PLAYABLE.match(w)}
    forced |= {m["word"]: m["category"] for m in meanings if PLAYABLE.match(m["word"])}
    groups = collections.defaultdict(list)
    for w in set(kinds) | set(forced):
        kind = main_kind(w, kinds.get(w, ()), adjectives)
        cat = forced.get(w) or CATEGORY.get(kind)
        if cat is None or is_blocked(w):
            continue
        if w in forced or (w not in skipped and freq[w] >= MIN_COUNT[cat]):
            groups[cat].append(w)

    words, chosen = [], set()
    for cat in ("isim", "fiil", "sifat", "zarf"):
        ranked = sorted(groups[cat], key=lambda w: (-freq[w], w))
        third = -(-len(ranked) // 3)
        for level in (1, 2, 3):
            part = sorted(ranked[(level - 1) * third:level * third])
            chosen.update(part)
            words.append(dict(category=cat, level=level, words=" ".join(part)))

    # Oyunun sormadığı ama oyuncu yazınca geçerli saydığı kelimeler
    accepted = sorted(w for w in kinds if w not in chosen and not is_blocked(w) and freq[w] >= MIN_ACCEPTED)
    # Gizli Kelime'de çekimli biçimler de tahmin edilebilsin (evler, geldi...)
    guesses = sorted(w for w, n in freq.items() if n >= 400 and len(w) == 5 and PLAYABLE.match(w)
                     and w not in chosen and w not in kinds and not is_blocked(w)
                     and not w.startswith(RUDE_STEMS))

    pack = dict(schema=1, id="temel", version=a.surum, title="Temel Paket", words=words, meanings=meanings,
                idioms=idioms, synonyms=synonyms, antonyms=antonyms,
                accepted=" ".join(accepted), guesses=" ".join(guesses))
    out = pathlib.Path(a.cikti)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(pack, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    for g in words:
        print(f"{g['category']:6} seviye {g['level']}: {len(g['words'].split())}")
    print("kelime:", len(chosen), "| ek geçerli:", len(accepted), "| tahmin:", len(guesses), "| tanım:", len(meanings),
          "| deyim:", len(idioms), "| eş:", len(synonyms), "| zıt:", len(antonyms), "| bayt:", out.stat().st_size)


if __name__ == "__main__":
    main()

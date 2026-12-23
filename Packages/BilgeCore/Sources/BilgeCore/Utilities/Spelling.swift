/// Şapkalı yazım. Harf oyunlarında karolar şapkasızdır (kağıt), okunan yerlerde doğru yazılış gösterilir (kâğıt).
public enum Spelling {
    private static let accented: [String: String] = [
        "kağıt": "kâğıt", "hikaye": "hikâye", "rüzgar": "rüzgâr", "imkan": "imkân", "kainat": "kâinat", "dükkan": "dükkân",
        "mekan": "mekân", "bekar": "bekâr", "tezgah": "tezgâh", "ikametgah": "ikametgâh", "güzergah": "güzergâh",
        "alim": "âlim", "aşık": "âşık", "aciz": "âciz", "mahkum": "mahkûm",
        "sükunet": "sükûnet", "mezkur": "mezkûr", "inkar": "inkâr", "eşkal": "eşkâl",
        "şikayet": "şikâyet", "zeka": "zekâ", "resmi": "resmî", "milli": "millî", "dini": "dinî", "ebedi": "ebedî",
        "fani": "fâni", "imkansız": "imkânsız", "günahkar": "günahkâr", "sanatkar": "sanatkâr", "vefakar": "vefakâr", "yadigar": "yadigâr",
        "kağıthane": "kâğıthane", "hakim": "hâkim", "hakimiyet": "hâkimiyet", "kahin": "kâhin", "katip": "kâtip",
        "kase": "kâse", "kabus": "kâbus", "kamil": "kâmil", "mükafat": "mükâfat", "efkarlı": "efkârlı", "sedefkar": "sedefkâr"
    ]
    public static func display(_ word: String) -> String { accented[word] ?? word }
}

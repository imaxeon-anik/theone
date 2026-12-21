"""theOne's languages, for the build scripts (the keyboard's own table is
qml/org/theone/keyboard/Languages.js).

fw: FrequencyWords folder, wikt: Wiktionary edition, cldr: CLDR annotations file.
nouns: capitals come from the language's own Wiktionary alone (German nouns); other
languages also need English Wiktionary to lack the lower-case word (only names left).
script: "cyrillic" keeps only Cyrillic words (default: Latin). typos: False skips the
typo list (Russian: "еще" and "ещё", "все" and "всё" are both written; ё is optional).
apostrophe: words may contain ' (Ukrainian "м'ясо"). fetch: False, data/<code>_50k.txt is made
by its own script, not fetch_words.py (Ukrainian: scripts/build_uk_words.py). credit:
where the capitals come from, for the word list's header.
typo_ratio: an unaccented spelling ("tres") is taken for a typo of its accented form
("très") when that is this many times more common (default 20; Swedish has many real
pairs such as saga/säga). final_accent: Italian, where "perche" and "citta" are about
as common as "perché" and "città" in the subtitles but still typos.
"""
LANGS = {
    "en": {"fw": "en", "wikt": "en", "cldr": "en"},
    "de": {"fw": "de", "wikt": "de", "cldr": "de", "nouns": True},
    "fr": {"fw": "fr", "wikt": "fr", "cldr": "fr"},
    "es": {"fw": "es", "wikt": "es", "cldr": "es"},
    "it": {"fw": "it", "wikt": "it", "cldr": "it", "final_accent": True},
    "pt": {"fw": "pt_br", "wikt": "pt", "cldr": "pt"},
    "nl": {"fw": "nl", "wikt": "nl", "cldr": "nl"},
    "sv": {"fw": "sv", "wikt": "sv", "cldr": "sv", "typo_ratio": 100},
    "da": {"fw": "da", "wikt": "da", "cldr": "da"},
    "nb": {"fw": "no", "wikt": "no", "cldr": "no"},
    "fi": {"fw": "fi", "wikt": "fi", "cldr": "fi"},
    "ru": {"fw": "ru", "wikt": "ru", "cldr": "ru", "script": "cyrillic", "typos": False},
    "uk": {"fw": "uk", "wikt": "uk", "cldr": "uk", "script": "cyrillic", "typos": False,
           "apostrophe": True, "fetch": False,
           "credit": "words and capitals checked against the Leipzig Corpora (via HeliBoard), CC BY 4.0"},
}

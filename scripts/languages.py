"""theOne's languages, for the build scripts (the keyboard's own table is
qml/org/theone/keyboard/Languages.js).

fw: FrequencyWords folder, wikt: Wiktionary edition, cldr: CLDR annotations file.
nouns: capitals come from the language's own Wiktionary alone (German nouns); other
languages also need English Wiktionary to lack the lower-case word (only names left).
script: "cyrillic" keeps only Cyrillic words (default: Latin). typos: False skips the
typo list (Russian: "еще" and "ещё", "все" and "всё" are both written; ё is optional).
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
}

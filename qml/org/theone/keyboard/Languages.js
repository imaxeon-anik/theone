.pragma library

// theOne's keyboard languages.
//   rows:     the three rows of letters (iOS layouts: QWERTZ, AZERTY, extra letters)
//   accents:  long-press letters that differ from Layouts.js ACCENTS, in iOS order
//   abc:      the letters key's label on the number and symbol pages (default "ABC")
//   correctRare: false: a rare word of the list is only corrected for a single slip
//             (Russian: most forms of a word are rare, so "елка" must not become "пока")
//   apostrophe: what the ' key and the ' in words are written as (Ukrainian ʼ, as on
//             the iPhone); inside the keyboard they stay '
//   evenRow3: shift, the third row's letters and backspace all the same width (Ukrainian's
//             ten letters, as on the iPhone)
//   start:    words offered at the start of a sentence; mid: after a word
// English is built in (Words.js, EmojiNames.js); every other language's word list and
// emoji names are loaded from lang/<code>.qml the first time it is used.
// The build scripts have their own table in scripts/languages.py.

var ORDER = ["en", "de", "fr", "es", "it", "pt", "nl", "sv", "da", "nb", "fi", "ru", "uk"]

var QWERTY = ["qwertyuiop", "asdfghjkl", "zxcvbnm"]

var LANGS = {
    en: { name: "English", rows: QWERTY,
          start: ["i", "the", "i'm"], mid: ["the", "to", "and"] },
    de: { name: "Deutsch", rows: ["qwertzuiopü", "asdfghjklöä", "yxcvbnm"],
          start: ["ich", "das", "wir"], mid: ["und", "die", "zu"] },
    fr: { name: "Français", rows: ["azertyuiop", "qsdfghjklm", "wxcvbn'"],
          accents: { e: "éèêëēėę", a: "àâæáäãåā", u: "ùûüúū", i: "îïìíįī", o: "ôœöòóøōõ", y: "ÿ" },
          start: ["je", "le", "la"], mid: ["de", "et", "la"] },
    es: { name: "Español", rows: ["qwertyuiop", "asdfghjklñ", "zxcvbnm"],
          accents: { a: "áàäâãåāæ", e: "éèëêēėę", i: "íïìîįī", o: "óòöôõøōœ", u: "úüùûū" },
          start: ["el", "la", "yo"], mid: ["de", "que", "y"] },
    it: { name: "Italiano", rows: QWERTY,
          accents: { a: "àáâäæãåā", e: "èéêëēėę", i: "ìíîïīį", o: "òóôöõøōœ", u: "ùúûüū" },
          start: ["io", "non", "il"], mid: ["e", "di", "che"] },
    pt: { name: "Português", rows: QWERTY,
          accents: { a: "ãáàâäåāæ", e: "éêèëēėę", i: "íìîïīį", o: "õóôòöøōœ", u: "úüùûū" },
          start: ["eu", "o", "a"], mid: ["de", "que", "e"] },
    nl: { name: "Nederlands", rows: QWERTY,
          accents: { e: "ëéèêēėę", i: "ïíìîīį", o: "öóòôõøōœ", u: "üúùûū" },
          start: ["ik", "het", "de"], mid: ["de", "en", "het"] },
    sv: { name: "Svenska", rows: ["qwertyuiopå", "asdfghjklöä", "zxcvbnm"],
          accents: { "ä": "æ", "ö": "ø" },
          start: ["jag", "det", "vi"], mid: ["och", "att", "i"] },
    da: { name: "Dansk", rows: ["qwertyuiopå", "asdfghjklæø", "zxcvbnm"],
          accents: { "æ": "ä", "ø": "ö" },
          start: ["jeg", "det", "vi"], mid: ["og", "at", "i"] },
    nb: { name: "Norsk", rows: ["qwertyuiopå", "asdfghjkløæ", "zxcvbnm"],
          accents: { "ø": "ö", "æ": "ä" },
          start: ["jeg", "det", "vi"], mid: ["og", "å", "i"] },
    fi: { name: "Suomi", rows: ["qwertyuiopå", "asdfghjklöä", "zxcvbnm"],
          accents: { "ä": "æ", "ö": "ø" },
          start: ["minä", "se", "me"], mid: ["ja", "on", "että"] },
    // Russian: the iPhone's ЙЦУКЕН keyboard, with its long-press letters (ё on е, ъ on ь;
    // the others are for other Cyrillic languages, as on the iPhone).
    ru: { name: "Русский", rows: ["йцукенгшщзх", "фывапролджэ", "ячсмитьбю"],
          accents: { "е": "ёӗєђē", "ь": "ъӏҍ" }, abc: "АБВ", correctRare: false,
          start: ["я", "это", "мы"], mid: ["и", "в", "не"] },
    // Ukrainian: the iPhone's keyboard, ґ on its own key and the apostrophe after є.
    uk: { name: "Українська", rows: ["йцукенгшщзхї", "фівапролджє'", "ячсмитьбюґ"],
          abc: "АБВ", correctRare: false, apostrophe: "ʼ", evenRow3: true,
          start: ["я", "це", "ми"], mid: ["і", "в", "не"] }
}

function get(code) {
    return LANGS[code] || LANGS.en
}

function valid(code) {
    return LANGS.hasOwnProperty(code)
}

// "en,de" (settings) -> ["en", "de"]: known codes only, in the user's order, never empty.
function parseList(s) {
    var out = [], parts = String(s || "").split(",")
    for (var i = 0; i < parts.length; ++i) {
        var c = parts[i].replace(/\s/g, "")
        if (valid(c) && out.indexOf(c) < 0)
            out.push(c)
    }
    return out.length > 0 ? out : ["en"]
}

// Checks the languages other than English: layouts, suggestions and autocorrect,
// capitals, elisions, swipe typing, emoji search, and that each keeps its own words.
//   QT_QPA_PLATFORM=offscreen qmlscene test_languages.qml
import QtQuick 2.6
import "../qml/org/theone/keyboard/Languages.js" as G
import "../qml/org/theone/keyboard/Layouts.js" as L
import "../qml/org/theone/keyboard/Predict.js" as P
import "../qml/org/theone/keyboard/Swipe.js" as S

Item {
    id: t
    property int failures: 0

    function check(name, ok, detail) {
        console.log((ok ? "PASS " : "FAIL ") + name + (ok ? "" : "  -> " + JSON.stringify(detail)))
        if (!ok) failures++
    }
    // What Keyboard.qml does on first use of a language.
    function load(code) {
        if (P.hasData(code))
            return true
        var c = Qt.createComponent("../qml/org/theone/keyboard/lang/" + code + ".qml")
        if (c.status !== Component.Ready) {
            console.log(c.errorString())
            return false
        }
        var o = c.createObject(t)
        P.register(code, o.words())
        L.registerEmojiNames(code, o.emoji())
        o.destroy()
        return true
    }
    function use(code) {
        load(code)
        P.use(code)
        P.init()
    }
    function auto(w) { return P.suggest(w).auto }
    function row(keys, r) {
        return keys.filter(function (k) { return k.type === "char" && k.row === r })
                   .map(function (k) { return k.ch }).join("")
    }
    // A swipe through the word's letters, a few points per stretch.
    function swipe(word) {
        var c = S.centres(), pts = []
        for (var i = 0; i < word.length; ++i) {
            var p = c[word.charAt(i)]
            if (i > 0) {
                var q = pts[pts.length - 1]
                for (var s = 1; s <= 4; ++s)
                    pts.push({ x: q.x + (p.x - q.x) * s / 4, y: q.y + (p.y - q.y) * s / 4 })
            } else {
                pts.push({ x: p.x, y: p.y })
            }
        }
        var res = S.decode(pts, "", 4)
        return res.length ? res[0].w : ""
    }

    Timer { running: true; interval: 10; onTriggered: run() }

    function run() {
        // --- every language loads -------------------------------------------------------
        for (var i = 0; i < G.ORDER.length; ++i) {
            var code = G.ORDER[i], t0 = Date.now()
            check(code + ": data loads", load(code), "")
            P.use(code)
            P.init()
            // Ukrainian keeps only the subtitle words that are Ukrainian (build_uk_words.py).
            check(code + ": word list", P.words.length > (code === "uk" ? 25000 : 40000), P.words.length)
            console.log(code + " load + init ms", Date.now() - t0)
            var keys = L.keysFor("letters", code, false)
            check(code + ": every letter of the layout is a key",
                  row(keys, 0) + row(keys, 1) + row(keys, 2) === G.get(code).rows.join(""),
                  row(keys, 0) + "|" + row(keys, 1) + "|" + row(keys, 2))
            var starts = P.next("", true)
            check(code + ": words for a sentence start", starts.length === 3, starts)
        }

        // --- layouts --------------------------------------------------------------------
        var de = L.keysFor("letters", "de", false)
        check("German: QWERTZ with ü, ö, ä", row(de, 0) === "qwertzuiopü" && row(de, 1) === "asdfghjklöä"
              && row(de, 2) === "yxcvbnm", row(de, 0))
        var top = de.filter(function (k) { return k.row === 0 })
        check("German: 11 keys fill the top row",
              Math.abs(top[0].x - L.MARGIN) < 0.01 && Math.abs(top[10].x + top[10].w - (L.REF_W - L.MARGIN)) < 0.01,
              top[0].x + " " + (top[10].x + top[10].w))
        var fr = L.keysFor("letters", "fr", false)
        check("French: AZERTY with an apostrophe key", row(fr, 0) === "azertyuiop" && row(fr, 2) === "wxcvbn'", row(fr, 0))
        var frE = fr.filter(function (k) { return k.ch === "e" })[0]
        check("French: é first on a long-pressed e", frE.accents.charAt(0) === "é", frE.accents)
        var multi = L.keysFor("letters", "de", true)
        check("two languages: a globe key below the keys and the emoji key by 123",
              multi.some(function (k) { return k.type === "globe" && k.row === 4 })
              && multi.some(function (k) { return k.type === "emoji" && k.row === 3 }), "")
        check("one language: no globe key",
              !L.keysFor("letters", "de", false).some(function (k) { return k.type === "globe" }), "")

        // --- German ---------------------------------------------------------------------
        use("de")
        check("German: nouns get their capital (haus -> Haus)", auto("haus") === "Haus", P.suggest("haus"))
        check("German: a typo in a noun (mädhcen -> Mädchen)", auto("mädhcen") === "Mädchen", P.suggest("mädhcen"))
        check("German: ss for ß (strasse -> Straße)", auto("strasse") === "Straße", P.suggest("strasse"))
        check("German: a missing umlaut (fur -> für)", auto("fur") === "für" || auto("fuer") === "für",
              P.suggest("fur").auto + " " + P.suggest("fuer").auto)
        check("German: verbs stay lower case (gehen)", auto("gehen") === "", P.suggest("gehen"))
        check("German: completions are capitalised (Mäd -> Mädchen)",
              P.suggest("mäd").items.indexOf("Mädchen") >= 0, P.suggest("mäd").items)
        check("German: sentence start offers Ich", P.next("", true)[0] === "Ich", P.next("", true))
        check("German: swipe uses the ü key (für)", swipe("für") === "für", swipe("für"))
        check("German: emoji search in German (herz)", L.searchEmoji("herz", 5, "de")[0] === "❤️",
              L.searchEmoji("herz", 5, "de"))
        check("German: English emoji words still work (heart)", L.searchEmoji("heart", 5, "de")[0] === "❤️",
              L.searchEmoji("heart", 5, "de"))
        P.learn("haus", "", true)
        check("German: keeping haus in lower case on purpose", P.display("haus", "") === "haus", P.display("haus", ""))
        P.learn("Quatschwort", "", true)
        P.learn("Quatschwort", "", false)
        check("German: learns a new word", P.isKnown("quatschwort"), "")

        // --- French ---------------------------------------------------------------------
        use("fr")
        check("French: a missing accent (ecole -> école)", auto("ecole") === "école", P.suggest("ecole"))
        check("French: très", auto("tres") === "très", P.suggest("tres"))
        check("French: an elision is left alone (c'est)", auto("c'est") === "", P.suggest("c'est"))
        check("French: the word after an elision is corrected (l'ecole -> l'école)",
              auto("l'ecole") === "l'école", P.suggest("l'ecole"))
        check("French: an elision on its own (qu')", auto("qu'") === "" && P.isKnown("qu'"), P.suggest("qu'"))
        check("French: completions keep the elision (j'ar -> j'arrive...)",
              P.suggest("j'ar").items.every(function (w) { return w.indexOf("j'") === 0 }), P.suggest("j'ar").items)
        check("French: names get a capital (michael)", auto("michael") === "Michael", P.suggest("michael"))
        check("French: emoji search (coeur)", L.searchEmoji("coeur", 10, "fr").indexOf("❤️") >= 0,
              L.searchEmoji("coeur", 10, "fr"))

        // --- Russian --------------------------------------------------------------------
        var ru = L.keysFor("letters", "ru", false)
        check("Russian: the iPhone's ЙЦУКЕН rows (11, 11, 9)",
              row(ru, 0) === "йцукенгшщзх" && row(ru, 1) === "фывапролджэ" && row(ru, 2) === "ячсмитьбю",
              row(ru, 0) + "|" + row(ru, 1) + "|" + row(ru, 2))
        var ruKey = function (c) { return ru.filter(function (k) { return k.ch === c })[0] }
        check("Russian: ё on a long-pressed е, ъ on ь, as on the iPhone",
              ruKey("е").accents === "ёӗєђē" && ruKey("ь").accents === "ъӏҍ", ruKey("е").accents + " " + ruKey("ь").accents)
        check("Russian: the letters key reads АБВ on the numbers page",
              L.keysFor("numbers", "ru", false).some(function (k) { return k.type === "mode" && k.label === "АБВ" }), "")
        check("other languages keep ABC",
              L.keysFor("numbers", "de", false).some(function (k) { return k.type === "mode" && k.label === "ABC" }), "")
        use("ru")
        check("Russian: a typo (спасибл -> спасибо)", auto("спасибл") === "спасибо", P.suggest("спасибл"))
        check("Russian: a missing letter (привт -> привет)", auto("привт") === "привет", P.suggest("привт"))
        check("Russian: a missing й (пожалуста -> пожалуйста)", auto("пожалуста") === "пожалуйста", P.suggest("пожалуста"))
        check("Russian: a rare real word is not changed (елка)", auto("елка") === "", P.suggest("елка"))
        check("Russian: еще and ещё are both words", auto("еще") === "" && auto("ещё") === "", P.suggest("еще"))
        check("Russian: ещ offers еще and ещё", P.suggest("ещ").items.indexOf("ещё") >= 0, P.suggest("ещ").items)
        check("Russian: sentence start offers Я", P.next("", true)[0] === "Я", P.next("", true))
        check("Russian: swipe (привет)", swipe("привет") === "привет", swipe("привет"))
        check("Russian: emoji search (пицца, сердце)", L.searchEmoji("пицца", 3, "ru")[0] === "🍕"
              && L.searchEmoji("сердце", 3, "ru")[0] === "❤️", L.searchEmoji("сердце", 3, "ru"))

        // --- Ukrainian ------------------------------------------------------------------
        var uk = L.keysFor("letters", "uk", false)
        check("Ukrainian: the iPhone's rows (12, 12 with the apostrophe, 10)",
              row(uk, 0) === "йцукенгшщзхї" && row(uk, 1) === "фівапролджє'" && row(uk, 2) === "ячсмитьбюґ",
              row(uk, 0) + "|" + row(uk, 1) + "|" + row(uk, 2))
        var ukTop = uk.filter(function (k) { return k.row === 0 })
        check("Ukrainian: 12 keys fill the top row",
              Math.abs(ukTop[0].x - L.MARGIN) < 0.01 && Math.abs(ukTop[11].x + ukTop[11].w - (L.REF_W - L.MARGIN)) < 0.01,
              ukTop[0].x + " " + (ukTop[11].x + ukTop[11].w))
        var ukRow3 = uk.filter(function (k) { return k.row === 2 })
        check("Ukrainian: shift, ten letters and backspace are as wide as the top row's keys",
              ukRow3.length === 12 && ukRow3[0].type === "shift" && ukRow3[11].type === "backspace"
              && ukRow3.every(function (k, j) { return Math.abs(k.w - ukTop[j].w) < 0.01 && Math.abs(k.x - ukTop[j].x) < 0.01 }),
              ukRow3.map(function (k) { return Math.round(k.w) }))
        var deShift = de.filter(function (k) { return k.type === "shift" })[0]
        var ruBksp = ru.filter(function (k) { return k.type === "backspace" })[0]
        check("other languages keep their shift and backspace", deShift.x === 9 && deShift.w === 70
              && ruBksp.x === 538 && ruBksp.w === 71, deShift.w + " " + ruBksp.w)
        check("Ukrainian: the letters key reads АБВ on the numbers page",
              L.keysFor("numbers", "uk", false).some(function (k) { return k.type === "mode" && k.label === "АБВ" }), "")
        check("Ukrainian: the apostrophe is ʼ; other languages keep '",
              G.get("uk").apostrophe === "ʼ" && G.get("fr").apostrophe === undefined && G.get("ru").apostrophe === undefined, "")
        use("uk")
        check("Ukrainian: a typo (дякуб -> дякую)", auto("дякуб") === "дякую", P.suggest("дякуб"))
        check("Ukrainian: a missing letter (привт -> привіт)", auto("привт") === "привіт", P.suggest("привт"))
        check("Ukrainian: apostrophe words are words (пам'ять, м'ясо)", P.isKnown("пам'ять") && P.isKnown("м'ясо"), "")
        check("Ukrainian: the apostrophe is put in (мясо -> м'ясо)", auto("мясо") === "м'ясо", P.suggest("мясо"))
        check("Ukrainian: the subtitles' Russian is left out (что, мне, потом)",
              !P.isKnown("что") && !P.isKnown("мне") && !P.isKnown("потом"), "")
        check("Ukrainian: and so are split halves (ять)", !P.isKnown("ять"), "")
        check("Ukrainian: names get a capital (україна -> Україна)", auto("україна") === "Україна", P.suggest("україна"))
        check("Ukrainian: sentence start offers Я", P.next("", true)[0] === "Я", P.next("", true))
        check("Ukrainian: swipe (привіт)", swipe("привіт") === "привіт", swipe("привіт"))
        check("Ukrainian: emoji search (серце)", L.searchEmoji("серце", 3, "uk")[0] === "❤️", L.searchEmoji("серце", 3, "uk"))

        // --- the others -----------------------------------------------------------------
        use("es")
        check("Spanish: ñ (manana -> mañana)", auto("manana") === "mañana", P.suggest("manana"))
        check("Spanish: está is a word, esta too", auto("esta") === "", P.suggest("esta"))
        check("Spanish: mas stays, más is offered", auto("mas") === "" && P.suggest("mas").items[0] === "más",
              P.suggest("mas"))
        use("it")
        check("Italian: perché", auto("perche") === "perché", P.suggest("perche"))
        check("Italian: città", auto("citta") === "città", P.suggest("citta"))
        check("Italian: un po' is a word", P.isKnown("po'"), "")
        use("pt")
        check("Portuguese: não", auto("nao") === "não", P.suggest("nao"))
        check("Portuguese: você", auto("voce") === "você", P.suggest("voce"))
        use("nl")
        check("Dutch: a typo (bedankr -> bedankt)", auto("bedankr") === "bedankt", P.suggest("bedankr"))
        use("sv")
        check("Swedish: å (pa -> på)", auto("pa") === "på" || P.suggest("pa").items.indexOf("på") >= 0, P.suggest("pa"))
        check("Swedish: a typo (kansek -> kanske)", auto("kansek") === "kanske", P.suggest("kansek"))
        check("Swedish: swipe uses the ä key (här)", swipe("här") === "här", swipe("här"))
        check("Swedish: saga is a word too (not säga)", auto("saga") === "", P.suggest("saga"))
        use("da")
        check("Danish: a typo (hvordn -> hvordan)", auto("hvordn") === "hvordan", P.suggest("hvordn"))
        use("nb")
        check("Norwegian: ø (hore -> høre)", auto("hore") === "høre" || P.suggest("hore").items.indexOf("høre") >= 0,
              P.suggest("hore"))
        use("fi")
        check("Finnish: a typo (kiitoa -> kiitos)", auto("kiitoa") === "kiitos", P.suggest("kiitoa"))

        // --- each language keeps its own words --------------------------------------------
        use("en")
        check("English after the others: teh -> the", auto("teh") === "the", P.suggest("teh"))
        check("English: no German words learned", !P.isKnown("quatschwort"), "")
        check("English: no German capitals", P.display("haus", "") === "haus", P.display("haus", ""))
        check("English: sentence start offers I", P.next("", true)[0] === "I", P.next("", true))
        check("English swipe after German: hello", swipe("hello") === "hello", swipe("hello"))
        use("de")
        check("German again: still knows its learned word", P.isKnown("quatschwort"), "")

        console.log(failures === 0 ? "ALL TESTS PASSED" : failures + " TEST(S) FAILED")
        Qt.quit()
    }
}

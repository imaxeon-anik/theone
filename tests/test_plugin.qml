// End-to-end test of plugin/theone.qml against a fake Maliit server.
//   QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software qmlscene -I fake -I ../qml test_plugin.qml
// Prints PASS/FAIL lines and quits.
import QtQuick 2.6
import com.meego.maliitquick 1.0
import Sailfish.Silica 1.0
import QtFeedback 5.0
import "../qml/org/theone/keyboard/LearnedDb.js" as D

Item {
    id: t
    width: 1080
    height: 2520

    // Each run starts with an empty learned-words database (it is kept between runs).
    Loader { id: loader }
    Component.onCompleted: {
        D.clear()
        D.clearEmoji()
        D.setMeta("forget", "")
        loader.source = "../plugin/theone.qml"
    }
    readonly property var kb: loader.item ? loader.item.children[0].children[0] : null
    property int failures: 0
    property int vibrations: 0   // the pulse count before holding backspace
    property int cursorSteps: 0  // trackpad cursor moves, counted from kb.cursorStep (right +1, left -1)
    property int linesUp: 0      // trackpad line moves, counted from kb.cursorLine
    property int linesDown: 0
    property int settingsOpened: 0  // kb.openSettings
    property int step: 0

    function check(name, ok, detail) {
        console.log((ok ? "PASS " : "FAIL ") + name + (ok ? "" : "  -> " + detail))
        if (!ok) failures++
    }
    function keyFor(pred) {
        for (var i = 0; i < kb.keys.length; ++i) if (pred(kb.keys[i])) return kb.keys[i]
        return null
    }
    function press(k, id) {
        kb.startTouch(id || 1, (k.x + k.w / 2) * kb.sx, (k.y + k.h / 2) * kb.sy)
    }
    function release(k, id) {
        kb.endTouch(id || 1, (k.x + k.w / 2) * kb.sx, (k.y + k.h / 2) * kb.sy, false)
    }
    function tap(k) { press(k); release(k) }
    // The hold menu: the key that opens it, and the y of its row i (the menu sits above the key).
    property var menuKey: null
    function holdMenu(ty) {
        menuKey = keyFor(function (k) { return k.type === ty && (ty !== "mode" || k.row === 3) })
        press(menuKey, 8)
        kb.holdKey(8)        // what the hold timer does (it can lose the race with this test's timer)
    }
    function menuRowY(i) {
        var top = Math.min(menuKey.y, 392), n = kb.menuItems.length
        var rowH = Math.min(kb.silica ? 56 : 50, (top - 12) / n) * kb.sy, pad = kb.silica ? 0 : 6 * kb.unit
        return top * kb.sy - (n * rowH + 2 * pad) + pad + (i + 0.5) * rowH
    }
    function chooseMenu(i) {
        var x = (menuKey.x + menuKey.w / 2) * kb.sx
        kb.moveTouch(8, x, menuRowY(i))
        kb.endTouch(8, x, menuRowY(i), false)
    }
    // Slide from 123: touch it, slide onto the key pred picks (on the numbers page), let go.
    // Returns whether the numbers page showed on touch.
    function slide123(pred) {
        var m = keyFor(function (k) { return k.type === "mode" && k.row === 3 })
        kb.startTouch(9, (m.x + m.w / 2) * kb.sx, (m.y + m.h / 2) * kb.sy)
        var shown = kb.page === "numbers"
        var k = keyFor(pred)
        kb.moveTouch(9, (k.x + k.w / 2) * kb.sx, (k.y + k.h / 2) * kb.sy)
        kb.endTouch(9, (k.x + k.w / 2) * kb.sx, (k.y + k.h / 2) * kb.sy, false)
        return shown
    }
    // Key size Wide + Tall: 10% taller, same width, text the same size, taps still land.
    function tallChecks() {
        var st = kb.storeLoader.item
        var h0 = kb.height, u0 = kb.unit, s0 = kb.sy
        var q = keyFor(function (k) { return k.ch === "q" })
        st.wideKeys = true
        st.tallKeys = true
        check("Wide + Tall: the keyboard is 10% taller, text the same size",
              Math.abs(kb.height / h0 - 1.1) < 0.01 && kb.unit === u0 && Math.abs(kb.sy / s0 - 1.1) < 0.001,
              h0 + " -> " + kb.height + ", unit " + u0 + " -> " + kb.unit)
        check("Wide + Tall: a tap at a key's centre still hits it",
              kb.keyAt((q.x + q.w / 2) * kb.sx, (q.y + q.h / 2) * kb.sy) === q, "")
        st.compact = true
        check("Wide + Tall, compact: 10% taller too", Math.abs(kb.height / Math.round(420 * s0) - 1.1) < 0.01, kb.height)
        st.compact = false
        st.wideKeys = false
        check("Tall alone (without Wide) is not a size: normal height", kb.height === h0, kb.height + " " + h0)
        st.tallKeys = false
        check("back to Standard: the normal height", kb.height === h0, kb.height + " " + h0)
    }
    // Custom keys row: tap, press or release slot i (of 10 across the row).
    function pressCustom(i) { kb.startTouch(12, (i + 0.5) * kb.width / 10, kb.barHeight / 2) }
    function releaseCustom(i) { kb.endTouch(12, (i + 0.5) * kb.width / 10, kb.barHeight / 2, false) }
    function tapCustom(i) { pressCustom(i); releaseCustom(i) }
    function settingsUi() {
        var d = loader.item.data
        for (var i = 0; i < d.length; ++i) if (d[i].iface === "com.jolla.settings.ui") return d[i]
        return null
    }
    // Trackpad, up and down: hold space (a later step checks it).
    property real tpX: 0
    property real tpY: 0
    property int edgeStop: 0
    function trackpadAt() {
        var s = keyFor(function (k) { return k.type === "space" })
        tpX = (s.x + s.w / 2) * kb.sx
        tpY = (s.y + s.h / 2) * kb.sy
        kb.startTouch(7, tpX, tpY)
    }
    function trackpadChecks(mode) {
        check(mode + ": holding space starts the trackpad", kb.trackpad, kb.trackpad)
        cursorSteps = 0; linesUp = 0; linesDown = 0
        kb.moveTouch(7, tpX, tpY + 37 * kb.sy)
        check(mode + ": sliding down moves a line down", linesDown === 1 && linesUp === 0, linesDown + "/" + linesUp)
        kb.moveTouch(7, tpX, tpY - 37 * kb.sy)
        check(mode + ": sliding up moves up", linesUp === 2, linesUp)
        linesUp = 0; linesDown = 0
        kb.moveTouch(7, tpX + 131 * kb.sx, tpY - 20 * kb.sy)
        check(mode + ": a sideways slide with a wobble keeps the line",
              cursorSteps === 10 && linesUp === 0 && linesDown === 0, cursorSteps + " " + linesUp + "/" + linesDown)
        // Rest at the bottom edge (checked after a pause).
        linesDown = 0
        kb.moveTouch(7, tpX + 131 * kb.sx, kb.height - 2 * kb.sy)
        linesDown = 0      // the slide itself may move a few lines; count only the repeat
    }
    function edgeChecks(mode) {
        check(mode + ": resting at the bottom edge keeps moving down", linesDown >= 3, linesDown)
        // Out of the edge (stays still) and to the right edge.
        kb.moveTouch(7, kb.width - 2 * kb.sx, kb.height - 30 * kb.sy)
        edgeStop = linesDown
        cursorSteps = 0
    }
    function edgeEnd(mode) {
        check(mode + ": leaving the bottom edge stops the lines", linesDown === edgeStop, linesDown + " " + edgeStop)
        check(mode + ": resting at the right edge keeps moving right", cursorSteps >= 5, cursorSteps)
        kb.endTouch(7, kb.width - 2 * kb.sx, kb.height - 30 * kb.sy, false)
        check(mode + ": letting go stops it and types nothing", !kb.trackpad && kb.edgeX === 0 && text() === "",
              kb.trackpad + " " + JSON.stringify(text()))
    }
    // Slide one finger through the word's letters.
    function swipe(word) {
        var pts = []
        for (var i = 0; i < word.length; ++i) {
            var c = word.charAt(i)
            var k = keyFor(function (kk) { return kk.type === "char" && kk.ch === c })
            pts.push({ x: (k.x + k.w / 2) * kb.sx, y: (k.y + k.h / 2) * kb.sy })
        }
        kb.startTouch(9, pts[0].x, pts[0].y)
        for (var j = 1; j < pts.length; ++j)
            for (var s = 1; s <= 5; ++s)
                kb.moveTouch(9, pts[j - 1].x + (pts[j].x - pts[j - 1].x) * s / 5,
                             pts[j - 1].y + (pts[j].y - pts[j - 1].y) * s / 5)
        var last = pts[pts.length - 1]
        kb.endTouch(9, last.x, last.y, false)
    }
    function tapChar(c) { tap(keyFor(function (k) { return k.type === "char" && k.ch === c })) }
    function tapType(ty) { tap(keyFor(function (k) { return k.type === ty })) }
    function text() { return MInputMethodQuick.surroundingText }
    function tapBar(i) {
        var x = (i + 0.5) * kb.width / 3, y = 30 * kb.sy
        kb.startTouch(7, x, y)
        kb.endTouch(7, x, y, false)
    }
    // What a restart does to the learned words: read them again from the database.
    function reloadLearned() { kb.loadLearned() }
    function findNamed(item, name) {
        if (!item)
            return null
        if (item.objectName === name && item.visible)
            return item
        var c = item.children || []
        for (var i = 0; i < c.length; ++i) {
            var f = findNamed(c[i], name)
            if (f)
                return f
        }
        return null
    }
    function clearText() {
        MInputMethodQuick.surroundingText = ""
        MInputMethodQuick.cursorPosition = 0
        kb.reset()
        loader.item.syncContext(true)
        loader.item.updateAutoCaps()
    }

    // Each step runs after a short delay so bindings and timers settle.
    property var steps: [
        function () { MInputMethodQuick.active = true },
        function () {
            var a = MInputMethodQuick.area
            check("input area covers the bottom of the screen",
                  a && Math.round(a.x) === 0 && Math.round(a.width) === 1080
                    && Math.round(a.y + a.height) === 2520 && Math.round(a.height) === Math.round(495 * 1080 / 618),
                  JSON.stringify(a))
            check("auto-capital at start of empty field", kb.shiftState === 1, kb.shiftState)
            check("ambience is read but off by default",
                  kb.ambienceMode === "off" && Qt.colorEqual(kb.ambienceColor, "#ff8c2e")
                    && Qt.colorEqual(kb.color, "#1f1f1f") && Qt.colorEqual(kb.accentColor, "#0a84ff"),
                  kb.ambienceMode + " " + kb.ambienceColor + " " + kb.color)
            kb.previewAmbience = { mode: "silica", light: false, highlight: "#c680ff", dimmer: "#1c0b2e" }
            check("Sailfish style: see-through panel, glass keys, solid balloon",
                  kb.silica && kb.color.a < 1 && kb.color.a > 0.5 && kb.keyColor.a < 0.3
                    && kb.popupColor.a === 1 && Qt.colorEqual(kb.textColor, "#ffffff"),
                  kb.color + " " + kb.keyColor + " " + kb.popupColor)
            kb.previewAmbience = null
            // The Sailfish style uses Sailfish's font unless "Sailfish font" is off in Settings.
            kb.storeLoader.item.ambience = "silica"
            check("Sailfish style uses the Sailfish font", kb.fontFamily === "Sail Sans Test", kb.fontFamily)
            kb.storeLoader.item.themeFont = false
            check("Sailfish font switch off keeps Inter", kb.fontFamily !== "Sail Sans Test" && kb.fontFamily !== "",
                  kb.fontFamily)
            kb.storeLoader.item.themeFont = true
            // Background: unset is the designed 82%; 0 is see-through (60%), 100 solid.
            check("Sailfish background default 82%", Math.abs(kb.color.a - 0.82) < 0.01, kb.color.a)
            kb.storeLoader.item.background = 100
            check("Background 100 is solid, with stronger key glass", Math.abs(kb.color.a - 1) < 0.01 && kb.keyColor.a > 0.1,
                  kb.color.a + " " + kb.keyColor.a)
            kb.storeLoader.item.background = 0
            check("Background 0 is see-through", Math.abs(kb.color.a - 0.6) < 0.01 && Math.abs(kb.keyColor.a - 0.06) < 0.01,
                  kb.color.a + " " + kb.keyColor.a)
            kb.storeLoader.item.background = -1
            tallChecks()
            // Wide keys: drawn bigger, but each key answers to exactly the same area.
            kb.storeLoader.item.ambience = "off"
            var q = keyFor(function (k) { return k.ch === "q" }), w = keyFor(function (k) { return k.ch === "w" })
            var edge = (q.x + q.w + w.x) / 2, y = (q.y + q.h / 2) * kb.sy
            var before = MInputMethodQuick.surroundingText
            kb.storeLoader.item.wideKeys = true
            check("wide keys grow by 1.5 units each side", kb.grow === 1.5, kb.grow)
            kb.startTouch(3, (edge - 0.3) * kb.sx, y); kb.endTouch(3, (edge - 0.3) * kb.sx, y, false)
            kb.startTouch(3, (edge + 0.3) * kb.sx, y); kb.endTouch(3, (edge + 0.3) * kb.sx, y, false)
            check("wide keys keep the boundary between q and w in the middle of the gap",
                  /qw$/i.test(MInputMethodQuick.surroundingText), JSON.stringify(MInputMethodQuick.surroundingText))
            kb.storeLoader.item.wideKeys = false
            MInputMethodQuick.surroundingText = before
            MInputMethodQuick.cursorPosition = before.length
            kb.reset()
            loader.item.syncContext(true)
            loader.item.updateAutoCaps()
            kb.storeLoader.item.ambience = "off"
            check("theOne Classic always uses Inter", kb.fontFamily !== "Sail Sans Test", kb.fontFamily)
            tapChar("h"); tapChar("i")
            check("first letter capital, then lower case", text() === "Hi", text())
        },
        function () {
            tapType("space")
            tapType("space")
            check("double space types a full stop", text() === "Hi. ", JSON.stringify(text()))
        },
        function () {
            check("auto-capital after full stop", kb.shiftState === 1, kb.shiftState)
            tapChar("o"); tapChar("k")
            tapType("backspace")
            check("backspace removes last letter", text() === "Hi. O", text())
            tapType("mode")
            check("123 opens numbers", kb.page === "numbers", kb.page)
            tapChar("1")
            tapChar("'")
            check("apostrophe on numbers returns to letters", kb.page === "letters" && text() === "Hi. O1'", kb.page + " " + text())
        },
        function () {
            tapType("shift"); tapType("shift")
            check("double-tap shift is caps lock", kb.shiftState === 2, kb.shiftState)
            tapChar("a"); tapChar("b")
            check("caps lock stays on", text() === "Hi. O1'AB" && kb.shiftState === 2, text() + " " + kb.shiftState)
            tapType("shift")
            check("shift turns caps lock off", kb.shiftState === 0, kb.shiftState)
            // Rollover: second finger lands before the first lifts.
            var x = keyFor(function (k) { return k.ch === "x" }), y = keyFor(function (k) { return k.ch === "y" })
            press(x, 1); press(y, 2); release(x, 1); release(y, 2)
            check("rollover typing keeps order", text() === "Hi. O1'ABxy", text())
            // Long press on e for accents.
            press(keyFor(function (k) { return k.ch === "e" }), 3)
        },
        function () {
            check("long press opens accents", kb.accentKey !== null && kb.accentKey.ch === "e", kb.accentKey)
            var e = keyFor(function (k) { return k.ch === "e" })
            kb.moveTouch(3, (e.x + e.w / 2 + 61) * kb.sx, (e.y + e.h / 2) * kb.sy - 80)
            kb.endTouch(3, 0, 0, false)
            check("slide to second accent types é", text() === "Hi. O1'ABxyé", text())
            tapType("return")
            check("return activates the action key", MInputMethodQuick.log.indexOf("action") >= 0, MInputMethodQuick.log)
            clearText()
            tapChar("t"); tapChar("e"); tapChar("h")
        },
        function () {
            var b = kb.bar
            check("bar shows the typed word and the correction",
                  b.length === 3 && b[0].quoted && b[0].text === "Teh" && b[1].text === "The" && b[1].auto,
                  JSON.stringify(b))
            tapType("space")
            check("space autocorrects", text() === "The ", JSON.stringify(text()))
            tapType("backspace")
            check("backspace undoes the correction", text() === "Teh", JSON.stringify(text()))
            tapType("space")
            check("undone word is kept", text() === "Teh ", JSON.stringify(text()))
            tapChar("d"); tapChar("o"); tapChar("n"); tapChar("t")
            kb.typeText(".")
            tapType("space")
            check("punctuation autocorrects too", text() === "Teh don't. ", JSON.stringify(text()))
        },
        function () {
            var b = kb.bar
            check("sentence start predictions", b.length === 3 && b[0].text === "I", JSON.stringify(b))
            tapBar(0)
            check("tapping a prediction types it with a space", text() === "Teh don't. I ", JSON.stringify(text()))
            tapChar("h"); tapChar("e"); tapChar("l"); tapChar("o")
        },
        function () {
            check("bar offers hello for helo", kb.bar.length > 1 && kb.bar[1].text === "hello", JSON.stringify(kb.bar))
            tapBar(1)
            check("tapping a suggestion replaces the word", text() === "Teh don't. I hello ", JSON.stringify(text()))
            tapBar(0)
            check("next-word predictions type at the cursor", /hello \S+ $/.test(text()), JSON.stringify(text()))
            clearText()
            MInputMethodQuick.hiddenText = true
        },
        function () {
            MInputMethodQuick.hiddenText = false
            clearText()
            swipe("hello")
            check("swipe typing is off by default: a slide just moves to the last letter",
                  text() === "O" && !kb.swiping, JSON.stringify(text()))
            kb.storeLoader.item.swipe = true     // builds the word index before the next step
        },
        function () {
            clearText()
            swipe("hello")
            check("swipe writes the word, with a capital at the start", text() === "Hello", JSON.stringify(text()))
            check("the swiped word is highlighted in the bar", kb.bar.length > 1 && kb.bar[0].text === "Hello" && kb.bar[0].auto,
                  JSON.stringify(kb.bar))
            swipe("world")
            check("the next swipe adds the space", text() === "Hello world", JSON.stringify(text()))
            tapType("backspace")
            check("backspace after a swipe removes the whole word", text() === "Hello ", JSON.stringify(text()))
            swipe("there")
            tapType("space")
            check("no double space and no autocorrect after a swipe", text() === "Hello there ", JSON.stringify(text()))
            swipe("were")
            var alt = kb.bar.length > 1 ? kb.bar[1].text : "?"
            tapBar(1)
            check("tapping another guess replaces the swiped word", text() === "Hello there " + alt + " ",
                  JSON.stringify(text()))
            // One-letter words are tapped between swipes: each starts a word of its own.
            clearText()
            swipe("may")
            tapChar("i")
            swipe("get")
            swipe("to")
            tapChar("a")
            swipe("team")
            check("a letter tapped after a swipe is a word of its own (\"I\", \"a\")",
                  text() === "May I get to a team", JSON.stringify(text()))
            // A short slide to the next key is still a correction, not a swipe.
            var q = keyFor(function (k) { return k.ch === "q" }), w = keyFor(function (k) { return k.ch === "w" })
            press(q, 4)
            kb.moveTouch(4, (w.x + w.w / 2) * kb.sx, (w.y + w.h / 2) * kb.sy)
            release(w, 4)
            check("short slide still moves to the neighbouring letter", /w$/.test(text()) && !kb.swiping,
                  JSON.stringify(text()))
            clearText()
            MInputMethodQuick.hiddenText = true
        },
        function () {
            swipe("hello")
            check("no swipe in password fields", text() === "o", JSON.stringify(text()))
            clearText()
        },
        function () {
            tapChar("t"); tapChar("e"); tapChar("h"); tapType("space")
            check("no autocorrect or auto-capital in password fields", text() === "teh " && kb.bar.length === 0,
                  JSON.stringify(text()) + " " + JSON.stringify(kb.bar))
            MInputMethodQuick.hiddenText = false
            clearText()
            MInputMethodQuick.surroundingText = "abc1"
            MInputMethodQuick.cursorPosition = 4
            loader.item.syncContext(true)
            tapChar("x"); tapType("space")
            check("no correction inside glued tokens", text() === "abc1x ", JSON.stringify(text()))
        },
        function () {
            // Address and search fields (the browser's): swipe works, with no suggestions.
            MInputMethodQuick.contentType = Maliit.UrlContentType
            clearText()
            swipe("hello")
            swipe("world")
            check("swipe works in a URL / search field", text() === "hello world" && kb.bar.length === 0,
                  JSON.stringify(text()) + " " + JSON.stringify(kb.bar))
            clearText()
            // Number and phone fields open the iOS-style number pad.
            MInputMethodQuick.active = false
            MInputMethodQuick.contentType = Maliit.NumberContentType
            MInputMethodQuick.active = true
        },
        function () {
            check("a number field opens the number pad", kb.page === "numpad"
                    && keyFor(function (k) { return k.ch === "5" && k.sub === "JKL" }) !== null, kb.page)
            Clipboard.text = ""
            kb.previewClipboard = null
            check("no strip on the number pad with nothing to paste", !kb.barVisible, kb.barVisible)
            check("the number pad is compact height with no strip",
                  kb.height === Math.round(420 * kb.sy) && keyFor(function (k) { return k.ch === "1" }).y === 9,
                  kb.height)
            kb.previewClipboard = "123"
            check("the strip comes back with something to paste",
                  kb.barVisible && kb.pasteChip && kb.height === Math.round(486 * kb.sy)
                  && keyFor(function (k) { return k.ch === "1" }).y === 75, kb.height)
            tapChar("7")
            check("the paste chip stays while digits are typed", kb.pasteChip && kb.bar.length === 0, kb.pasteChip)
            tapType("backspace")
            kb.previewClipboard = null
            tapChar("4"); tapChar("2"); tapChar("."); tapChar("5")
            check("the number pad types digits and a point", text() === "42.5", JSON.stringify(text()))
            var five = keyFor(function (k) { return k.ch === "5" })
            press(five)
            check("no letter balloon while a number pad key is held", kb.popupKey === null, kb.popupKey)
            kb.endTouch(1, 0, 0, true)       // let go without typing
            check(". holds , and - on the number pad", keyFor(function (k) { return k.ch === "." }).accents === ",-", "")
            tapType("backspace")
            check("backspace on the number pad", text() === "42.", JSON.stringify(text()))
            tapType("mode")
            check("ABC leaves the number pad", kb.page === "letters", kb.page)
            check("letters are full height again", kb.height === Math.round((kb.compact ? 420 : 495) * kb.sy), kb.height)
            clearText()
            MInputMethodQuick.active = false
            MInputMethodQuick.contentType = Maliit.PhoneNumberContentType
            MInputMethodQuick.active = true
        },
        function () {
            check("a phone field opens the phone pad with +", kb.page === "phonepad"
                    && keyFor(function (k) { return k.ch === "+" && k.accents === "*#" }) !== null, kb.page)
            var plus = keyFor(function (k) { return k.ch === "+" })
            check("the phone pad's + reads +*# and has no box, nor does backspace, as on iOS",
                  plus.label === "+*#" && plus.plain === true
                  && keyFor(function (k) { return k.type === "backspace" }).plain === true
                  && !keyFor(function (k) { return k.ch === "0" }).plain, JSON.stringify(plus))
            tapChar("+")
            check("tapping +*# types +", text() === "+", JSON.stringify(text()))
            clearText()
            MInputMethodQuick.active = false
            MInputMethodQuick.contentType = Maliit.FreeTextContentType
            MInputMethodQuick.active = true
            clearText()
        },
        function () {
            // Emoji search: the search field takes the letters, the app gets only the emoji.
            clearText()
            tapType("emoji")
            check("emoji key opens the emoji page", kb.page === "emoji", kb.page)
            kb.startEmojiSearch()
            check("search shows the letters and hides the suggestion bar",
                  kb.emojiSearch && kb.page === "letters" && !kb.barVisible && !kb.canSwipe,
                  kb.emojiSearch + " " + kb.page + " " + kb.barVisible)
            kb.pressShift()
            check("shift shows off while searching", kb.labelFor(keyFor(function (k) { return k.type === "char" })) === "q", "")
            tapChar("p"); tapChar("i"); tapChar("z"); tapChar("z"); tapChar("a")
            check("letters go to the search, in lower case", kb.searchText === "pizza", JSON.stringify(kb.searchText))
            check("nothing is typed into the app while searching", text() === "", JSON.stringify(text()))
            check("pizza finds the pizza", kb.searchResults[0] === "\ud83c\udf55", JSON.stringify(kb.searchResults))
            kb.typeText(kb.searchResults[0], true)
            check("a picked emoji is typed into the app", text() === "\ud83c\udf55", JSON.stringify(text()))
            check("the search stays open after picking", kb.emojiSearch && kb.searchText === "pizza", kb.emojiSearch)
            tapType("backspace")
            check("backspace edits the search, not the app",
                  kb.searchText === "pizz" && text() === "\ud83c\udf55", JSON.stringify(kb.searchText) + " " + JSON.stringify(text()))
            tapType("backspace"); tapType("backspace"); tapType("backspace"); tapType("backspace"); tapType("backspace")
            tapType("space")
            check("no leading space in the search", kb.searchText === "", JSON.stringify(kb.searchText))
            tapChar("x"); tapChar("q"); tapChar("z")
            check("no matches gives an empty row", kb.searchResults.length === 0, JSON.stringify(kb.searchResults))
            tapType("return")
            check("Done leaves the search for normal typing",
                  !kb.emojiSearch && kb.page === "letters" && kb.searchText === "" && text() === "\ud83c\udf55",
                  kb.emojiSearch + " " + kb.page + " " + JSON.stringify(text()))
            tapChar("h"); tapChar("i")
            check("after the search the letters go to the app again", text().toLowerCase() === "\ud83c\udf55hi", JSON.stringify(text()))
            kb.startEmojiSearch()
            tapChar("c")
            tapType("emoji")
            check("the emoji key goes back to the emoji page", kb.page === "emoji" && !kb.emojiSearch,
                  kb.page + " " + kb.emojiSearch)
            kb.startEmojiSearch()
            kb.reset()
            check("reset ends the search", !kb.emojiSearch && kb.searchText === "", kb.emojiSearch)
        },
        // Paste chip: the clipboard in the bar's left slot while no word is typed.
        function () {
            check("Clipboard history is off by default", kb.clipLimit === 1, kb.clipLimit)
            // These checks are of the chip itself: the history off, and nothing in it yet.
            kb.storeLoader.item.clipHistory = 1
            Clipboard.text = ""
            clearText()
            check("no paste chip with an empty clipboard", !kb.pasteChip && kb.slotItem(0) === (kb.bar[0] || null), "")
            Clipboard.text = "https://example.com/a b"
            check("the preview is one line", kb.clipPreview === "https://example.com/a b", JSON.stringify(kb.clipPreview))
            check("paste chip shows when the clipboard has text",
                  kb.pasteChip && kb.slotItem(0).paste === true && kb.slotItem(1) === (kb.bar[0] || null),
                  kb.pasteChip + " " + JSON.stringify(kb.slotItem(0)))
            tapBar(0)
            check("tapping the chip pastes the clipboard", text() === "https://example.com/a b", JSON.stringify(text()))
            clearText()
            tapChar("h")
            check("the chip hides while a word is typed", !kb.pasteChip && kb.slotItem(0) === (kb.bar[0] || null),
                  kb.pasteChip + " " + JSON.stringify(kb.slotItem(0)))
            tapType("space")
            check("the chip comes back after a space", kb.pasteChip, kb.pasteChip)
            kb.startTouch(7, kb.width / 6, 30 * kb.sy)
            check("tapping not held yet: no menu", !kb.clipMenuOpen, kb.clipMenuOpen)
        },
        // Nothing: the steps are 600 ms apart, but the time a step itself takes counts against
        // the 500 ms hold, so give the hold a whole extra step.
        function () {},
        function () {
            // The test drives the hold itself rather than waiting for the 0.5 s timer: on a busy
            // build machine a timer can still be pending when a later step checks it.
            kb.chipHeld()        // what the hold timer does
            var m = kb.clipMenuPanel
            check("holding the chip (history off): a menu, Delete latest copy", kb.clipMenuOpen && m.visible && m.rows === 1,
                  kb.clipMenuOpen + " " + m.rows)
            var before = text()
            kb.moveTouch(7, m.x + m.width / 2, m.y + m.rowsTop + m.rowH / 2)
            kb.endTouch(7, m.x + m.width / 2, m.y + m.rowsTop + m.rowH / 2, false)
            check("Delete latest copy clears the clipboard and types nothing", Clipboard.text === "" && text() === before,
                  JSON.stringify(Clipboard.text) + " " + JSON.stringify(text()))
            check("no chip once the clipboard is empty", !kb.pasteChip, kb.pasteChip)
            Clipboard.text = "secret"
            kb.startTouch(7, kb.width / 6, 30 * kb.sy)
            kb.moveTouch(7, kb.width / 6, kb.barHeight + 60 * kb.sy)
            kb.endTouch(7, kb.width / 6, kb.barHeight + 60 * kb.sy, false)
            check("sliding down off the chip does nothing", text() === before && Clipboard.text === "secret",
                  JSON.stringify(text()))
            kb.startTouch(7, kb.width / 6, 30 * kb.sy)
            kb.moveTouch(7, kb.width / 2, 30 * kb.sy)
            kb.moveTouch(7, kb.width / 2, kb.barHeight + 60 * kb.sy)
            kb.endTouch(7, kb.width / 2, kb.barHeight + 60 * kb.sy, false)
            check("a swipe let go below the bar does nothing either", text() === before && Clipboard.text === "secret",
                  JSON.stringify(text()))
            clearText()
            MInputMethodQuick.hiddenText = true
        },
        function () {
            check("the chip shows where suggestions are off", !kb.predictions && kb.barVisible && kb.pasteChip,
                  kb.predictions + " " + kb.barVisible + " " + kb.pasteChip)
            check("no clipboard preview in password fields, a hint for the swipe instead",
                  kb.hiddenText && kb.clipPreview === "Swipe: paste & delete",
                  kb.hiddenText + " " + JSON.stringify(kb.clipPreview))
            tapBar(0)
            check("and pastes there too", text() === "secret", JSON.stringify(text()))
            MInputMethodQuick.hiddenText = false
            Clipboard.text = ""
            clearText()
        },
        // Key vibration: one pulse per key press; none for the bar, backspace repeats, or
        // with the setting off.
        function () {
            clearText()
            var n = FeedbackLog.count
            tapChar("a")
            check("a key press vibrates once", FeedbackLog.count === n + 1, FeedbackLog.count - n)
            n = FeedbackLog.count
            tapBar(1)
            check("the suggestion bar doesn't vibrate", FeedbackLog.count === n, FeedbackLog.count - n)
            t.vibrations = FeedbackLog.count
            var b = keyFor(function (k) { return k.type === "backspace" })
            kb.startTouch(8, (b.x + b.w / 2) * kb.sx, (b.y + b.h / 2) * kb.sy)
        },
        function () {
            // 600 ms of holding backspace: it repeats, but only the press vibrated.
            var b = keyFor(function (k) { return k.type === "backspace" })
            kb.endTouch(8, (b.x + b.w / 2) * kb.sx, (b.y + b.h / 2) * kb.sy, false)
            check("holding backspace vibrates once, not on each repeat",
                  FeedbackLog.count === t.vibrations + 1, FeedbackLog.count - t.vibrations)
            kb.storeLoader.item.keyVibration = false
            var n = FeedbackLog.count
            tapChar("a")
            check("no vibration with Key vibration off", FeedbackLog.count === n, FeedbackLog.count - n)
            kb.storeLoader.item.keyVibration = true
            clearText()
        },

        // Trackpad: only a still hold on space starts it; a slide on space doesn't.
        function () {
            clearText()
            var s = keyFor(function (k) { return k.type === "space" })
            var x = (s.x + s.w / 2) * kb.sx, y = (s.y + s.h / 2) * kb.sy
            kb.startTouch(6, x, y)
            kb.moveTouch(6, x + 0.4 * 60.9 * kb.sx, y)     // a small wobble keeps the hold
            check("a short slide on space doesn't start the trackpad", !kb.trackpad, kb.trackpad)
        },
        // Nothing: give the 420 ms hold a whole extra step (see the paste chip hold).
        function () {},
        function () {
            var s = keyFor(function (k) { return k.type === "space" })
            var x = (s.x + s.w / 2 + 0.4 * 60.9) * kb.sx, y = (s.y + s.h / 2) * kb.sy
            check("holding space starts the trackpad", kb.trackpad, kb.trackpad)
            t.cursorSteps = 0
            kb.moveTouch(6, x, y)
            check("the trackpad starts where the finger is, without a jump", t.cursorSteps === 0, t.cursorSteps)
            kb.endTouch(6, x, y, false)
            check("releasing the trackpad types nothing", text() === "" && !kb.trackpad, JSON.stringify(text()))
            // A slide longer than half a key before the hold cancels it.
            s = keyFor(function (k) { return k.type === "space" })
            x = (s.x + s.w / 2) * kb.sx
            kb.startTouch(6, x, y)
            kb.moveTouch(6, x + 61 * kb.sx, y)
        },
        function () {},
        function () {
            var s = keyFor(function (k) { return k.type === "space" })
            var x = (s.x + s.w / 2 + 61) * kb.sx, y = (s.y + s.h / 2) * kb.sy
            check("a slide on space then a pause doesn't start the trackpad", !kb.trackpad, kb.trackpad)
            kb.endTouch(6, x, y, false)
            check("a slide on space types a space", text() === " ", JSON.stringify(text()))
            clearText()
            trackpadAt()
        },
        // Trackpad up and down, and resting at the edges, in the standard and compact layouts.
        function () {},
        function () { trackpadChecks("standard") },
        function () {},
        function () { edgeChecks("standard") },
        function () {},
        function () { edgeEnd("standard"); kb.storeLoader.item.compact = true },
        function () { trackpadAt() },
        function () {},
        function () { trackpadChecks("compact") },
        function () {},
        function () { edgeChecks("compact") },
        function () {},
        function () { edgeEnd("compact"); kb.storeLoader.item.compact = false; clearText() },

        // Edit bar: Cut | Copy | Paste while text is selected.
        function () {
            clearText()
            Clipboard.text = ""
            MInputMethodQuick.surroundingText = "hello world"
            MInputMethodQuick.cursorPosition = 11
            MInputMethodQuick.anchorPosition = 6
            check("a selection shows Cut and Copy", kb.editBar && kb.slotItem(0).edit === "cut"
                  && kb.slotItem(1).edit === "copy" && kb.slotItem(2) === null && kb.word === "",
                  JSON.stringify([kb.slotItem(0), kb.slotItem(1), kb.slotItem(2)]) + " " + kb.word)
            tapBar(1)
            check("Copy puts the selection on the clipboard and leaves the text",
                  Clipboard.text === "world" && text() === "hello world", JSON.stringify(Clipboard.text) + " " + JSON.stringify(text()))
            check("Copy shows Copied with a tick", kb.copiedFlash && kb.slotItem(1).text === "Copied \u2713",
                  JSON.stringify(kb.slotItem(1)))
            check("no Paste in the edit bar by default (selecting already copies)", kb.slotItem(2) === null,
                  JSON.stringify(kb.slotItem(2)))
            kb.editPaste = true
            check("with editPaste on, Paste joins the bar", kb.slotItem(2) && kb.slotItem(2).edit === "paste",
                  JSON.stringify(kb.slotItem(2)))
            tapBar(0)
            check("the tick goes with the selection", !kb.copiedFlash, kb.copiedFlash)
            check("Cut copies and deletes the selection", Clipboard.text === "world" && text() === "hello " && !kb.hasSelection,
                  JSON.stringify(text()) + " " + kb.hasSelection)
            check("without a selection the bar is back to the paste chip", kb.pasteChip && !kb.editBar, kb.pasteChip)
            MInputMethodQuick.surroundingText = "hello there"
            MInputMethodQuick.cursorPosition = 11
            MInputMethodQuick.anchorPosition = 6
            tapBar(2)
            check("Paste replaces the selection", text() === "hello world", JSON.stringify(text()))
            MInputMethodQuick.hiddenText = true
            MInputMethodQuick.surroundingText = "secret"
            MInputMethodQuick.cursorPosition = 6
            MInputMethodQuick.anchorPosition = 0
            check("no Cut or Copy in password fields, only Paste",
                  kb.slotItem(0) && kb.slotItem(0).edit === "paste" && kb.slotItem(1) === null,
                  JSON.stringify([kb.slotItem(0), kb.slotItem(1)]))
            kb.editPaste = false
            MInputMethodQuick.anchorPosition = -1
            MInputMethodQuick.hiddenText = false
            // Typing over a selection starts a new word: no autocorrect reaching into the text before it.
            MInputMethodQuick.surroundingText = "hello world"
            MInputMethodQuick.cursorPosition = 11
            MInputMethodQuick.anchorPosition = 6
            tapChar("x")
            tapType("space")
            check("typing over a selection replaces it and keeps the text before",
                  /^hello \S+ $/.test(text()), JSON.stringify(text()))
            MInputMethodQuick.anchorPosition = -1
            // Fast typing: the app has replaced the selection but not reported it yet.
            MInputMethodQuick.surroundingText = "hello "
            MInputMethodQuick.cursorPosition = 6
            kb.word = "world"
            kb.selectedText = "world"
            tapChar("x"); tapChar("y")
            check("fast typing over a selection keeps every letter of the new word",
                  kb.word === "xy" && !kb.hasSelection && text() === "hello xy", kb.word + " " + JSON.stringify(text()))
            // Space over a selection, right after another space: just a space, no full stop.
            MInputMethodQuick.surroundingText = "one two"
            MInputMethodQuick.cursorPosition = 7
            kb.resetWord()
            kb.recent = "two"
            tapType("space")
            MInputMethodQuick.cursorPosition = 8
            MInputMethodQuick.anchorPosition = 4
            tapType("space")
            check("space over a selection replaces it, no double-space full stop",
                  text() === "one  " && !kb.hasSelection, JSON.stringify(text()))
            MInputMethodQuick.anchorPosition = -1
            MInputMethodQuick.hiddenText = false
            Clipboard.text = ""
            clearText()
        },

        function () {
            clearText()
            check("one language: the emoji key sits below the keys, no globe",
                  keyFor(function (k) { return k.type === "emoji" && k.row === 4 }) !== null
                    && keyFor(function (k) { return k.type === "globe" }) === null, "")
            kb.storeLoader.item.languages = "en,de"
            check("two languages: a globe key below the keys, the emoji key next to 123",
                  keyFor(function (k) { return k.type === "globe" && k.row === 4 }) !== null
                    && keyFor(function (k) { return k.type === "emoji" && k.row === 3 }) !== null, "")
            tapType("globe")
            check("the globe key switches to German (QWERTZ, ü)",
                  kb.language === "de" && keyFor(function (k) { return k.ch === "ü" }) !== null
                    && keyFor(function (k) { return k.ch === "z" }).row === 0,
                  kb.language)
            check("the language in use is remembered", String(kb.storeLoader.item.language) === "de",
                  kb.storeLoader.item.language)
        },
        function () {
            clearText()
            "madchen".split("").forEach(tapChar)
            tapType("space")
            check("German autocorrect: Madchen -> Mädchen", text() === "Mädchen ", JSON.stringify(text()))
            check("German words are learned into their own store",
                  kb.savedLearned("de").w["mädchen"] > 0 && !kb.savedLearned("en").w["mädchen"],
                  JSON.stringify(kb.savedLearned("de").w))
            kb.startTouch(5, 60 * kb.sx, 437 * kb.sy)      // hold the globe key
            kb.holdKey(5)        // what the hold timer does (it can lose the race with this test's timer)
        },
        function () {
            check("holding the globe key lists the languages, nothing picked yet", kb.langMenuKey !== null
                  && kb.langMenuIndex === -1, kb.langMenuIndex)
            // Slide up to English (Keyboard Settings… is the first row) and let go.
            var rowH = 50 * kb.sy, pad = 6 * kb.unit, h = 3 * rowH + 2 * pad
            var y = 392 * kb.sy - h + pad + 1.5 * rowH
            kb.moveTouch(5, 60 * kb.sx, y)
            kb.endTouch(5, 60 * kb.sx, y, false)
            check("picking English from the list", kb.language === "en" && kb.langMenuKey === null
                    && keyFor(function (k) { return k.ch === "y" }).row === 0, kb.language)
            clearText()
            "yuo".split("").forEach(tapChar)
            tapType("space")
            check("English words again after German", text() === "You ", JSON.stringify(text()))
            kb.storeLoader.item.languages = "en"
            check("back to one language: no globe key", keyFor(function (k) { return k.type === "globe" }) === null, "")
        },
        // Compact layout: no strip, swipe on space for languages; the emoji key setting.
        function () {
            clearText()
            var st = kb.storeLoader.item, h0 = kb.height
            function key(ty, row) { return keyFor(function (k) { return k.type === ty && (row === undefined || k.row === row) }) }
            function swipeSpace(dx) {
                var s = key("space"), x = (s.x + s.w / 2) * kb.sx, y = (s.y + s.h / 2) * kb.sy
                kb.startTouch(6, x, y)
                kb.moveTouch(6, x + dx * kb.sx, y)
                kb.endTouch(6, x + dx * kb.sx, y, false)
            }
            st.compact = true
            check("compact: shorter, nothing below the keys, emoji next to 123",
                  kb.height < h0 && keyFor(function (k) { return k.row === 4 }) === null && key("emoji", 3) !== null,
                  kb.height + " " + h0)
            st.languages = "en,de"
            check("compact, two languages: no globe key", key("globe") === null, "")
            swipeSpace(30)
            check("compact: a short swipe on space types a space, keeps the language",
                  kb.language === "en" && text() === " ", kb.language + " " + JSON.stringify(text()))
            clearText()
            swipeSpace(100)
            check("compact: swipe right on space switches to German, types nothing",
                  kb.language === "de" && text() === "", kb.language + " " + JSON.stringify(text()))
            swipeSpace(-100)
            check("compact: swipe left on space switches back", kb.language === "en", kb.language)
            tapType("space")
            check("compact: a tap on space still types a space", text() === " ", JSON.stringify(text()))
            st.emojiKey = false
            check("emoji key off: no emoji key, wider space", key("emoji") === null && key("space").w === 294, "")
            st.compact = false
            check("emoji key off, two languages, not compact: the globe stays below the keys",
                  key("globe", 4) !== null && key("emoji") === null, "")
            st.languages = "en"
            check("emoji key off, one language: nothing below the keys",
                  keyFor(function (k) { return k.row === 4 }) === null, "")
            st.emojiKey = true
            clearText()
            // Hold menu: two languages, standard layout: the globe.
            st.languages = "en,de"
            settingsOpened = 0
            holdMenu("globe")
        },
        function () {},
        function () {
            check("holding the globe: Keyboard Settings… on top, then the languages",
                  kb.langMenuKey !== null && JSON.stringify(kb.menuItems) === '["settings","en","de"]'
                  && kb.langMenuIndex === -1, JSON.stringify(kb.menuItems) + " " + kb.langMenuIndex)
            chooseMenu(0)
            check("choosing Keyboard Settings… opens the settings, keeps the language",
                  settingsOpened === 1 && kb.language === "en" && kb.langMenuKey === null, settingsOpened + " " + kb.language)
            var ui = settingsUi()
            check("the plugin hides the keyboard and opens the theOne settings page",
                  ui && ui.calls.length === 1 && ui.calls[0].indexOf("showPage") >= 0
                  && ui.calls[0].indexOf("system_settings/system/theone_keyboard") >= 0
                  && MInputMethodQuick.log.indexOf("userHide") >= 0, ui ? JSON.stringify(ui.calls) : "no interface")
            holdMenu("globe")
        },
        function () {},
        function () {
            var gx = (menuKey.x + menuKey.w / 2) * kb.sx
            kb.moveTouch(8, gx, menuRowY(2))
            check("sliding onto a row picks it", kb.langMenuIndex === 2, kb.langMenuIndex)
            kb.moveTouch(8, gx, menuRowY(-3))       // overshoot above the menu
            check("off the menu (above): nothing picked", kb.langMenuIndex === -1, kb.langMenuIndex)
            var mp = kb.holdMenuPanel
            kb.moveTouch(8, mp.x + mp.width + 20 * kb.sx, menuRowY(2))     // beside the Classic box
            check("off the menu (beside it): nothing picked", kb.langMenuIndex === -1, kb.langMenuIndex)
            kb.endTouch(8, mp.x + mp.width + 20 * kb.sx, menuRowY(2), false)
            check("letting go off the menu changes nothing", kb.language === "en" && settingsOpened === 1
                  && kb.langMenuKey === null, kb.language + " " + settingsOpened)
            holdMenu("globe")
            kb.moveTouch(8, gx, menuRowY(2))
            kb.endTouch(8, gx, menuRowY(2), false)
            check("choosing a language in the menu still switches", kb.language === "de" && settingsOpened === 1, kb.language)
            // Sailfish style: the same menu as a full-width panel.
            kb.storeLoader.item.ambience = "silica"
            kb.setLanguage("en")
            holdMenu("globe")
            check("Sailfish style: the hold menu is a full-width panel", kb.langMenuKey !== null
                  && kb.holdMenuPanel.x === 0 && kb.holdMenuPanel.width === kb.width && kb.holdMenuPanel.radius === 0
                  && kb.langMenuIndex === -1, kb.holdMenuPanel.x + " " + kb.holdMenuPanel.width + " " + kb.langMenuIndex)
            chooseMenu(2)
            check("Sailfish style: choosing a language still switches", kb.language === "de" && settingsOpened === 1, kb.language)
            kb.storeLoader.item.ambience = "off"
            kb.storeLoader.item.languages = "en"
            holdMenu("emoji")
        },
        function () {},
        function () {
            check("one language: holding the emoji key shows only Keyboard Settings…, nothing picked",
                  kb.langMenuKey !== null && JSON.stringify(kb.menuItems) === '["settings"]' && kb.langMenuIndex === -1,
                  JSON.stringify(kb.menuItems) + " " + kb.langMenuIndex)
            chooseMenu(0)
            check("one language: sliding onto it and letting go opens the settings", settingsOpened === 2 && kb.page === "letters", settingsOpened + " " + kb.page)
            kb.storeLoader.item.languages = "en,de"
            kb.storeLoader.item.compact = true
            holdMenu("emoji")
        },
        function () {},
        function () {
            check("compact: holding the emoji key shows only Keyboard Settings…, no languages",
                  kb.langMenuKey !== null && JSON.stringify(kb.menuItems) === '["settings"]' && kb.langMenuIndex === -1,
                  JSON.stringify(kb.menuItems))
            release(menuKey, 8)
            check("a slow tap on the emoji key opens the emoji page", kb.page === "emoji" && settingsOpened === 2,
                  kb.page + " " + settingsOpened)
            kb.page = "letters"
            kb.storeLoader.item.emojiKey = false
            holdMenu("mode")
        },
        function () {},
        function () {
            check("compact, emoji key off: holding 123 shows only Keyboard Settings…",
                  kb.langMenuKey !== null && JSON.stringify(kb.menuItems) === '["settings"]', JSON.stringify(kb.menuItems))
            var mx = (menuKey.x + menuKey.w / 2) * kb.sx
            kb.moveTouch(8, mx, menuRowY(0))
            kb.moveTouch(8, mx, (menuKey.y + menuKey.h / 2) * kb.sy)   // and back off the menu
            kb.endTouch(8, mx, (menuKey.y + menuKey.h / 2) * kb.sy, false)
            check("sliding off the menu again: letting go opens the numbers", kb.page === "numbers" && settingsOpened === 2,
                  kb.page + " " + settingsOpened)
            kb.page = "letters"
            tap(menuKey)
            check("a tap on 123 still opens the numbers", kb.page === "numbers", kb.page)
            tap(keyFor(function (k) { return k.type === "mode" && k.row === 3 }))
            var st = kb.storeLoader.item
            st.emojiKey = true
            st.compact = false
            st.languages = "en"
            kb.language = "en"
            tap(keyFor(function (k) { return k.type === "emoji" }))
            check("a tap on the emoji key still opens the emoji page", kb.page === "emoji", kb.page)
            kb.page = "letters"
            clearText()
            // Slide from 123, as on iOS.
            check("touching 123 shows the numbers at once", slide123(function (k) { return k.ch === "," })
                  && text() === "," && kb.page === "letters", kb.page + " " + JSON.stringify(text()))
            slide123(function (k) { return k.ch === "." })
            check("sliding from 123 to . types it and comes back", text() === ",." && kb.page === "letters",
                  kb.page + " " + JSON.stringify(text()))
            slide123(function (k) { return k.type === "space" })
            check("sliding from 123 to space types a space and comes back", text() === ",. " && kb.page === "letters",
                  kb.page + " " + JSON.stringify(text()))
            slide123(function (k) { return k.type === "backspace" })
            check("sliding from 123 onto backspace types nothing, stays on the numbers",
                  text() === ",. " && kb.page === "numbers", kb.page + " " + JSON.stringify(text()))
            kb.page = "letters"
            var m = keyFor(function (k) { return k.type === "mode" && k.row === 3 })
            var mx = (m.x + m.w / 2) * kb.sx, my = (m.y + m.h / 2) * kb.sy
            kb.startTouch(9, mx, my)
            kb.moveTouch(9, mx + 6 * kb.sx, my)
            kb.endTouch(9, mx + 6 * kb.sx, my, false)
            check("a tap on 123 (with a wobble) stays on the numbers", kb.page === "numbers" && text() === ",. ", kb.page)
            tapChar("?")
            check("a separate tap on a symbol stays on the numbers", kb.page === "numbers" && text() === ",. ?", kb.page)
            kb.page = "letters"
            clearText()
            // Compact, emoji key off: 123's hold menu waits 0.8 s.
            kb.storeLoader.item.compact = true
            kb.storeLoader.item.emojiKey = false
        },
        function () {
            var m = keyFor(function (k) { return k.type === "mode" && k.row === 3 })
            kb.startTouch(9, (m.x + m.w / 2) * kb.sx, (m.y + m.h / 2) * kb.sy)
        },
        function () {
            check("123 held about 0.6 s: no menu yet, its 0.8 s wait is on",
                  kb.langMenuKey === null && kb.page === "numbers"
                  && kb.slideMenuTimer.interval === 800 && kb.slideMenuTimer.pointId === 9,
                  kb.langMenuKey + " " + kb.slideMenuTimer.interval)
            kb.holdKey(9)        // what the 0.8 s timer does (it may still be pending on a busy machine)
            check("123 held still: the Keyboard Settings… menu", kb.langMenuKey !== null
                  && JSON.stringify(kb.menuItems) === '["settings"]', kb.langMenuKey)
            var m = kb.langMenuKey
            kb.endTouch(9, (m.x + m.w / 2) * kb.sx, (m.y + m.h / 2) * kb.sy, false)
            check("letting go without picking stays on the numbers", kb.page === "numbers" && settingsOpened === 2,
                  kb.page + " " + settingsOpened)
            kb.page = "letters"
            kb.storeLoader.item.compact = false
            kb.storeLoader.item.emojiKey = true
            clearText()
        },
        // Auto-Correction off: suggestions stay, nothing is replaced.
        function () {
            var st = kb.storeLoader.item
            st.autoCorrect = false
            clearText()
            "teh".split("").forEach(tapChar)
            check("Auto-Correction off: suggestions still show, none is the automatic pick",
                  kb.bar.length > 1 && kb.bar.every(function (b) { return !b.auto }), JSON.stringify(kb.bar))
            tapType("space")
            check("Auto-Correction off: space keeps the typed word", text() === "Teh ", JSON.stringify(text()))
            "dont".split("").forEach(tapChar)
            kb.typeText(".")
            check("Auto-Correction off: punctuation keeps it too", text() === "Teh dont.", JSON.stringify(text()))
            tapType("space")
            "teh".split("").forEach(tapChar)
            tapBar(1)
            check("Auto-Correction off: a suggestion can still be tapped", /^Teh dont\. The? $/.test(text()) || text() === "Teh dont. The ",
                  JSON.stringify(text()))
            clearText()
            st.customKeys = true
            "teh".split("").forEach(tapChar)
            tapCustom(1)
            check("Custom keys with Auto-Correction off: nothing is replaced", text() === "Teh.", JSON.stringify(text()))
            st.customKeys = false
            // A word typed twice is learned (and then never corrected): typos typed while
            // Auto-Correction is off must not be.
            clearText()
            "dont".split("").forEach(tapChar); tapType("space")
            "dont".split("").forEach(tapChar); tapType("space")
            st.autoCorrect = true
            clearText()
            // ("teh" was learned earlier in these tests, when its correction was undone.)
            "dont".split("").forEach(tapChar)
            tapType("space")
            check("Auto-Correction back on: a typo kept while it was off is corrected again",
                  text() === "Don't ", JSON.stringify(text()))
            clearText()
        },
        // A rare word in the list is left alone, with the common one offered in the bar
        // (mba, btw). Nothing typed in capitals is autocorrected (OMG, BRB).
        function () {
            clearText()
            "a".split("").forEach(tapChar)
            tapType("space")
            "mba".split("").forEach(tapChar)
        },
        function () {
            check("a rare word offers the common one, not as the automatic pick (mba: ma)",
                  kb.bar.some(function (b) { return b.text === "ma" && !b.auto }), JSON.stringify(kb.bar))
            tapType("space")
            "btw".split("").forEach(tapChar)
            tapType("space")
            check("a rare word in the list stays (mba, btw)", text() === "A mba btw ", JSON.stringify(text()))
            clearText()
            kb.shiftState = 2
            "omg".split("").forEach(tapChar)
            tapType("space")
            "brb".split("").forEach(tapChar)
            tapType("space")
            kb.shiftState = 0
            check("caps lock: an unknown word stays (OMG, BRB)", text() === "OMG BRB ", JSON.stringify(text()))
            clearText()
            "brb".split("").forEach(tapChar)
            tapType("space")
            check("lower case: an unknown word is still corrected (brb)", text() !== "brb " && text() !== "Brb ",
                  JSON.stringify(text()))
            clearText()
        },
        // Clipboard history (Settings: 1 off, 2-5 copies), in memory only.
        function () {
            var st = kb.storeLoader.item
            clearText()
            Clipboard.text = ""
            st.clipHistory = 3
            kb.clipHistory = []
            Clipboard.text = "alpha"
            Clipboard.text = ""
            Clipboard.text = "beta"
            check("clipboard history: copies kept newest first, empty clipboards skipped",
                  JSON.stringify(kb.clipHistory) === JSON.stringify(["beta", "alpha"]), JSON.stringify(kb.clipHistory))
            Clipboard.text = "beta gamma"
            check("a growing selection is one copy (beta -> beta gamma)",
                  JSON.stringify(kb.clipHistory) === JSON.stringify(["beta gamma", "alpha"]), JSON.stringify(kb.clipHistory))
            kb.clipTime = 0
            Clipboard.text = "alpha"
            check("a repeat moves to the top", JSON.stringify(kb.clipHistory) === JSON.stringify(["alpha", "beta gamma"]),
                  JSON.stringify(kb.clipHistory))
            kb.clipTime = 0
            Clipboard.text = "delta"
            kb.clipTime = 0
            Clipboard.text = "epsilon"
            check("at most as many as the setting", JSON.stringify(kb.clipHistory) === JSON.stringify(["epsilon", "delta", "alpha"]),
                  JSON.stringify(kb.clipHistory))
            st.clipHistory = 2
            check("lowering the setting drops the oldest", JSON.stringify(kb.clipHistory) === JSON.stringify(["epsilon", "delta"]),
                  JSON.stringify(kb.clipHistory))
            // Hold the chip: the list; let go on a row to paste that copy.
            var x = kb.width / 6, y = 30 * kb.sy
            kb.startTouch(7, x, y)
            kb.chipHeld()            // what the hold timer does
            var m = kb.clipMenuPanel
            check("holding the chip opens the list: the copies, then Clear", kb.clipMenuOpen && m.visible && m.rows === 3,
                  kb.clipMenuOpen + " " + m.rows)
            var rowY = function (i) { return m.y + m.rowsTop + (i + 0.5) * m.rowH }
            kb.moveTouch(7, m.x + m.width / 2, rowY(1))
            check("sliding down picks a row", kb.clipMenuIndex === 1, kb.clipMenuIndex)
            kb.endTouch(7, m.x + m.width / 2, rowY(1), false)
            check("letting go pastes that copy", text() === "delta" && !kb.clipMenuOpen, JSON.stringify(text()))
            clearText()
            kb.startTouch(7, x, y)
            kb.chipHeld()
            kb.moveTouch(7, m.x + m.width / 2, m.y + m.height + 40 * kb.sy)
            kb.endTouch(7, m.x + m.width / 2, m.y + m.height + 40 * kb.sy, false)
            check("letting go off the list does nothing", text() === "" && kb.clipHistory.length === 2 && Clipboard.text === "epsilon",
                  JSON.stringify(text()) + " " + kb.clipHistory.length)
            kb.startTouch(7, x, y)
            kb.chipHeld()
            kb.moveTouch(7, m.x + m.width / 2, rowY(2))
            kb.endTouch(7, m.x + m.width / 2, rowY(2), false)
            check("Clear clipboard empties the history and the clipboard", kb.clipHistory.length === 0 && Clipboard.text === "",
                  JSON.stringify(kb.clipHistory) + " " + JSON.stringify(Clipboard.text))
            // Opening the keyboard: on the phone the clipboard reads empty, then the same again.
            // That is one copy, not two.
            Clipboard.text = "eta"
            kb.clipTime = 0
            Clipboard.text = "theta"
            Clipboard.text = ""
            Clipboard.text = "theta"
            check("the keyboard opening (empty, then the same text) adds nothing",
                  JSON.stringify(kb.clipHistory) === JSON.stringify(["theta", "eta"]), JSON.stringify(kb.clipHistory))
            // The Paste chip on the Custom keys row (on the right): the same list, under it.
            st.customKeys = true
        },
        function () {
            var m = kb.clipMenuPanel
            var cx = (6 + 2) * kb.width / 10, cy = kb.barHeight / 2
            clearText()
            kb.startTouch(12, cx, cy)
            kb.chipHeld()
            check("custom keys: holding the Paste chip opens the list on the right",
                  kb.customRow && kb.clipMenuOpen && m.x + m.width > kb.width * 0.9 && m.rows === 3,
                  kb.customRow + " " + kb.clipMenuOpen + " " + m.x + " " + m.rows)
            var ry = m.y + m.rowsTop + 1.5 * m.rowH
            kb.moveTouch(12, m.x + m.width / 2, ry)
            kb.endTouch(12, m.x + m.width / 2, ry, false)
            check("custom keys: letting go on a copy pastes it", text() === "eta", JSON.stringify(text()))
            clearText()
            var st = kb.storeLoader.item, x = kb.width / 6, y = 30 * kb.sy
            st.customKeys = false
            Clipboard.text = ""
            // Off (1): nothing is kept; holding the chip opens the menu with Delete latest copy.
            var rowY = function (i) { return m.y + m.rowsTop + (i + 0.5) * m.rowH }
            st.clipHistory = 1
            Clipboard.text = "zeta"
            check("off: nothing is kept", kb.clipHistory.length === 0, JSON.stringify(kb.clipHistory))
            kb.startTouch(7, x, y)
            kb.chipHeld()
            check("off: holding opens the menu with one row", kb.clipMenuOpen && m.rows === 1, kb.clipMenuOpen + " " + m.rows)
            kb.endTouch(7, x, y, false)
            check("off: letting go off the menu does nothing", Clipboard.text === "zeta", JSON.stringify(Clipboard.text))
            kb.startTouch(7, x, y)
            kb.chipHeld()
            kb.moveTouch(7, m.x + m.width / 2, rowY(0))
            kb.endTouch(7, m.x + m.width / 2, rowY(0), false)
            check("off: Delete latest copy clears the clipboard", Clipboard.text === "", JSON.stringify(Clipboard.text))
            st.clipHistory = 5
            MInputMethodQuick.hiddenText = true
        },
        function () {
            Clipboard.text = "pw-123"
            check("password field: a copy is not kept", kb.clipHistory.indexOf("pw-123") < 0, JSON.stringify(kb.clipHistory))
            MInputMethodQuick.hiddenText = false
            kb.storeLoader.item.clipHistory = 1
            Clipboard.text = ""
            clearText()
        },
        // Swipe the Paste chip: paste once (the copy is pasted, then deleted from the clipboard
        // and the history). Works in every field; in password fields there is no list.
        function () {
            var st = kb.storeLoader.item
            st.clipHistory = 3
            clearText()
            Clipboard.text = ""
            kb.clipTime = 0
            Clipboard.text = "12 Main Street"
            kb.clipTime = 0
            Clipboard.text = "hunter2"
            var x = kb.width / 6, y = 30 * kb.sy
            kb.startTouch(7, x, y)
            kb.moveTouch(7, x + 60 * kb.sx, y)
            check("swiping the chip: it reads Paste & delete", kb.chipSwiped, kb.chipSwiped)
            kb.endTouch(7, x + 60 * kb.sx, y, false)
            check("swipe: pastes the latest copy", text() === "hunter2", JSON.stringify(text()))
            check("swipe: deletes it from the history, the next copy is the clipboard now",
                  Clipboard.text === "12 Main Street" && JSON.stringify(kb.clipHistory) === JSON.stringify(["12 Main Street"]),
                  JSON.stringify(Clipboard.text) + " " + JSON.stringify(kb.clipHistory))
            check("and the chip shows its preview", kb.clipPreview === "12 Main Street", JSON.stringify(kb.clipPreview))
            clearText()
            // Another app empties the clipboard (a password app after a while): that copy leaves
            // the history too, once the clipboard has stayed empty.
            kb.clipTime = 0
            Clipboard.text = "pw-from-vault"
            Clipboard.text = ""
            check("emptied by another app: the copy is not offered meanwhile",
                  kb.clipHistory[0] === "pw-from-vault" && kb.chipText === "12 Main Street",
                  JSON.stringify(kb.clipHistory) + " " + JSON.stringify(kb.chipText))
            kb.clipEmptied()        // what the timer does after a second
            check("and then it leaves the history", JSON.stringify(kb.clipHistory) === JSON.stringify(["12 Main Street"]),
                  JSON.stringify(kb.clipHistory))
            check("the chip offers the next copy, with its preview", kb.pasteChip && kb.chipText === "12 Main Street"
                  && kb.clipPreview === "12 Main Street", JSON.stringify(kb.clipPreview))
            tapBar(0)
            check("tapping it pastes that copy", text() === "12 Main Street", JSON.stringify(text()))
            clearText()
            // Opening the keyboard empties the clipboard only for a moment: nothing leaves.
            kb.clipTime = 0
            Clipboard.text = "kept copy"
            Clipboard.text = ""
            Clipboard.text = "kept copy"
            kb.clipEmptied()
            check("emptied only for a moment: nothing leaves the history", kb.clipHistory[0] === "kept copy"
                  && kb.clipHistory.length === 2, JSON.stringify(kb.clipHistory))
            Clipboard.text = ""
            kb.clipEmptied()
            clearText()
            kb.startTouch(7, x, y)
            kb.moveTouch(7, x + 10 * kb.sx, y)
            kb.endTouch(7, x + 10 * kb.sx, y, false)
            check("a small move is still a tap (pastes, keeps the copy)", text() === "12 Main Street"
                  && kb.clipHistory[0] === "12 Main Street" && !kb.chipSwiped, JSON.stringify(text()) + " " + kb.clipHistory.length)
            clearText()
            kb.clipTime = 0
            Clipboard.text = "s3cret"
            MInputMethodQuick.hiddenText = true
        },
        function () {
            var x = kb.width / 6, y = 30 * kb.sy
            check("password field: the chip, no preview, the swipe hint", kb.pasteChip
                  && kb.clipPreview === "Swipe: paste & delete", JSON.stringify(kb.clipPreview))
            // The hint fits the chip: every key size, compact or not, and on the Custom keys row.
            var st2 = kb.storeLoader.item, fits = []
            var sizes = [[false, false], [true, false], [true, true]]
            for (var row = 0; row < 2; ++row) {
                st2.customKeys = row === 1
                for (var cmp = 0; cmp < 2; ++cmp) {
                    st2.compact = cmp === 1
                    for (var z = 0; z < sizes.length; ++z) {
                        st2.wideKeys = sizes[z][0]
                        st2.tallKeys = sizes[z][1]
                        var tag = (row ? "custom" : "bar") + (cmp ? "/compact" : "") + "/" + sizes[z].join("/")
                        kb.chipSwiped = true      // the title while swiping: Paste & delete
                        var names = row === 1 ? ["customChipPreview", "customChipTitle"] : ["chipPreview", "chipTitle"]
                        for (var nm = 0; nm < 2; ++nm) {
                            var pv = findNamed(kb, names[nm])
                            if (!pv)
                                fits.push(tag + ":" + names[nm] + ":none")
                            else if (pv.implicitWidth > pv.width + 0.5)
                                fits.push(tag + ":" + names[nm] + ":" + Math.round(pv.implicitWidth) + ">" + Math.round(pv.width))
                        }
                        kb.chipSwiped = false
                    }
                }
            }
            st2.customKeys = false
            st2.compact = false
            st2.wideKeys = false
            st2.tallKeys = false
            check("the hint and Paste & delete fit the chip everywhere", fits.length === 0, fits.join(" "))
            var m = kb.clipMenuPanel
            kb.startTouch(7, x, y)
            kb.chipHeld()
            check("password field: holding shows only Delete latest copy, no copies", kb.clipMenuOpen && m.rows === 1
                  && !kb.clipMenuFull && kb.clipHistory.length > 0, kb.clipMenuOpen + " " + m.rows)
            kb.endTouch(7, x, y, true)
            kb.startTouch(7, x, y)
            kb.moveTouch(7, x - 60 * kb.sx, y)
            kb.endTouch(7, x - 60 * kb.sx, y, false)
            check("password field: swiping pastes the password and deletes it", text() === "s3cret"
                  && Clipboard.text !== "s3cret" && kb.clipHistory.indexOf("s3cret") < 0,
                  JSON.stringify(text()) + " " + JSON.stringify(Clipboard.text) + " " + JSON.stringify(kb.clipHistory))
            clearText()
            MInputMethodQuick.hiddenText = false
            kb.storeLoader.item.customKeys = true
        },
        function () {
            // Clipboard empty, history left: the Custom keys row still has the Paste chip.
            kb.clipTime = 0
            Clipboard.text = "spare copy"
            kb.clipTime = 0
            Clipboard.text = "to be cleared"
            Clipboard.text = ""     // a password app empties the clipboard
            kb.clipEmptied()
            check("custom keys: the chip from the history when the clipboard is empty",
                  Clipboard.text === "" && kb.customTargetAt((6 + 2) * kb.width / 10) === "paste",
                  kb.customTargetAt((6 + 2) * kb.width / 10))
            // The Paste chip on the Custom keys row swipes the same way.
            kb.clipTime = 0
            Clipboard.text = "one-time code 4711"
            var cx = (6 + 2) * kb.width / 10, cy = kb.barHeight / 2
            kb.startTouch(12, cx, cy)
            kb.moveTouch(12, cx - 60 * kb.sx, cy)
            kb.endTouch(12, cx - 60 * kb.sx, cy, false)
            check("custom keys: swiping the chip pastes and deletes", text() === "one-time code 4711"
                  && Clipboard.text !== "one-time code 4711" && kb.clipHistory.indexOf("one-time code 4711") < 0,
                  JSON.stringify(text()) + " " + JSON.stringify(Clipboard.text))
            clearText()
            kb.storeLoader.item.customKeys = false
            kb.clipTime = 0
            Clipboard.text = "spare copy"
            kb.clipTime = 0
            Clipboard.text = "to be cleared"
            Clipboard.text = ""     // a password app empties the clipboard
            kb.clipEmptied()
            MInputMethodQuick.contentType = Maliit.UrlContentType
        },
        function () {
            check("a field without suggestions: the bar shows the chip from the history",
                  Clipboard.text === "" && kb.barVisible && kb.pasteChip, kb.barVisible + " " + kb.pasteChip)
            MInputMethodQuick.contentType = Maliit.NumberContentType
        },
        function () {
            check("number pad: the strip shows the chip from the history", kb.padPage && kb.padStrip && kb.pasteChip,
                  kb.padPage + " " + kb.padStrip + " " + kb.pasteChip)
            MInputMethodQuick.contentType = Maliit.FreeTextContentType
            kb.storeLoader.item.clipHistory = 1
            Clipboard.text = ""
        },
        // The letter balloon and the accent popup of the top row stay inside the keyboard (it
        // can draw nowhere else), in every key size, compact or not.
        function () {
            var st = kb.storeLoader.item, bad = [], n = 0
            var sizes = [[false, false], [true, false], [true, true]]
            for (var cmp = 0; cmp < 2; ++cmp) {
                st.compact = cmp === 1
                for (var z = 0; z < sizes.length; ++z) {
                    st.wideKeys = sizes[z][0]
                    st.tallKeys = sizes[z][1]
                    var tag = (cmp ? "compact/" : "") + sizes[z].join("/")
                    var top = kb.keys.filter(function (k) { return k.type === "char" && k.row === 0 })
                    for (var i = 0; i < top.length; ++i) {
                        kb.popupKey = top[i]
                        var p = kb.keyPopupItem
                        if (p.headTop < 2 * kb.unit - 0.01 || p.headTop >= p.ky)
                            bad.push(tag + " " + top[i].ch + " balloon " + Math.round(p.headTop))
                        ++n
                        if (top[i].accents) {
                            kb.accentKey = top[i]
                            if (kb.accentPopupItem.y < 2 * kb.unit - 0.01)
                                bad.push(tag + " " + top[i].ch + " accents " + Math.round(kb.accentPopupItem.y))
                            kb.accentKey = null
                        }
                    }
                    kb.popupKey = null
                }
            }
            st.compact = false
            st.wideKeys = false
            st.tallKeys = false
            check("top row: the balloon and the accents fit inside the keyboard (" + n + " cases)",
                  bad.length === 0 && n > 0, bad.join(", "))
            var q = kb.keys.filter(function (k) { return k.ch === "q" || k.ch === "Q" })[0]
            var a = kb.keys.filter(function (k) { return k.ch === "a" || k.ch === "A" })[0]
            kb.popupKey = a
            var aTop = kb.keyPopupItem.headTop, aH = kb.keyPopupItem.headH
            check("lower rows: the balloon is unchanged", Math.abs(kb.keyPopupItem.headBottom - aTop - aH) < 0.01,
                  aTop + " " + aH)
            kb.popupKey = null
        },
        // Russian: Cyrillic words are words (capitals, autocorrect, the text before the cursor).
        function () {
            var st = kb.storeLoader.item
            var langs = st.languages, lang = kb.language
            st.languages = "en,ru"
            kb.setLanguage("ru")
            clearText()
            "привт".split("").forEach(tapChar)
            tapType("space")
            check("Russian: a capital at the start and autocorrect (привт -> Привет)", text() === "Привет ",
                  JSON.stringify(text()))
            // A word already in the field before the cursor is continued and corrected.
            clearText()
            MInputMethodQuick.surroundingText = "мы спсиб"
            MInputMethodQuick.cursorPosition = 8
            loader.item.syncContext(true)
            tapChar("о")
            tapType("space")
            check("Russian: a word before the cursor is picked up (спсибо -> спасибо)", text() === "мы спасибо ",
                  JSON.stringify(text()))
            // A Cyrillic word with a capital inside keeps it once learned (typed twice).
            clearText()
            for (var v = 0; v < 2; ++v) {
                "мы".split("").forEach(tapChar)
                tapType("space")
                kb.shiftState = 1
                tapChar("в")
                kb.shiftState = 1
                "контакте".split("").forEach(tapChar)
                tapType("space")
            }
            "мы".split("").forEach(tapChar)
            tapType("space")
            "вконтакте".split("").forEach(tapChar)
            tapType("space")
            check("Russian: a mixed spelling (ВКонтакте) is learned", /мы ВКонтакте $/.test(text()), JSON.stringify(text()))
            tapType("mode")
            check("Russian: the numbers page has АБВ", keyFor(function (k) { return k.type === "mode" && k.label === "АБВ" }) !== null,
                  kb.page)
            kb.page = "letters"
            kb.setLanguage(lang)
            st.languages = langs
            clearText()
        },
        // Ukrainian: the apostrophe key writes ʼ, words with it are words, and ʼ already in
        // the text is read back. In English the same key still writes '.
        function () {
            var st = kb.storeLoader.item
            var langs = st.languages, lang = kb.language
            st.languages = "en,uk"
            kb.setLanguage("uk")
            clearText()
            "м'ясо".split("").forEach(tapChar)
            tapType("space")
            check("Ukrainian: the apostrophe key writes ʼ (Мʼясо)", text() === "Мʼясо ", JSON.stringify(text()))
            "мясо".split("").forEach(tapChar)
            tapType("space")
            check("Ukrainian: autocorrect puts ʼ in (мясо -> мʼясо)", text() === "Мʼясо мʼясо ", JSON.stringify(text()))
            clearText()
            MInputMethodQuick.surroundingText = "памʼят"
            MInputMethodQuick.cursorPosition = 7
            loader.item.syncContext(true)
            tapChar("ь")
            check("Ukrainian: a word with ʼ before the cursor is picked up", kb.word === "пам'ять", kb.word)
            clearText()
            kb.pasteText("don't")
            check("Ukrainian: pasted text keeps its own apostrophe", text() === "don't", JSON.stringify(text()))
            clearText()
            kb.setLanguage("en")
            check("English: the apostrophe is still written '", kb.forApp("don't") === "don't", kb.forApp("don't"))
            kb.setLanguage(lang)
            st.languages = langs
            clearText()
        },
        // A word typed in capitals is not learned in capitals: "IS" must not turn "is" into "IS".
        function () {
            clearText()
            kb.shiftState = 2
            "is".split("").forEach(tapChar)
            kb.shiftState = 0
            tapType("space")
            "it".split("").forEach(tapChar)
            tapType("space")
            "is".split("").forEach(tapChar)
            tapType("space")
            check("after typing IS in capitals, is stays is", text() === "IS it is ", JSON.stringify(text()))
            clearText()
            "is".split("").forEach(tapChar)
            tapType("space")
            check("and at a sentence start it is Is", text() === "Is ", JSON.stringify(text()))
            // WHO in capitals stays WHO; who stays who.
            clearText()
            kb.shiftState = 2
            "who".split("").forEach(tapChar)
            kb.shiftState = 0
            tapType("space")
            "who".split("").forEach(tapChar)
            tapType("space")
            check("WHO in capitals stays WHO, then who stays who", text() === "WHO who ", JSON.stringify(text()))
            // NASA typed twice in capitals: nasa in lower case stays nasa.
            clearText()
            for (var n = 0; n < 2; ++n) {
                kb.shiftState = 2
                "nasa".split("").forEach(tapChar)
                kb.shiftState = 0
                tapType("space")
            }
            "nasa".split("").forEach(tapChar)
            tapType("space")
            check("NASA learned twice in capitals: nasa stays nasa", text() === "NASA NASA nasa ", JSON.stringify(text()))
            // Mixed spellings are still learned: iPhone.
            // (a word is learned once typed twice)
            clearText()
            for (var m = 0; m < 2; ++m) {
                "my".split("").forEach(tapChar)
                tapType("space")
                tapChar("i")
                kb.shiftState = 1
                "phone".split("").forEach(tapChar)
                tapType("space")
            }
            check("typing iPhone mid-sentence", text() === "My iPhone my iPhone ", JSON.stringify(text()))
            "my".split("").forEach(tapChar)
            tapType("space")
            "iphone".split("").forEach(tapChar)
            tapType("space")
            check("a mixed spelling (iPhone) is still learned", /my iPhone $/.test(text()), JSON.stringify(text()))
            // A capitals spelling stored before the fix is ignored.
            kb.flush()
            D.save("en", { words: [{ word: "is", count: 9, spelling: "IS" }], pairs: [] })
            kb.loadLearned()
            clearText()
            "it".split("").forEach(tapChar)
            tapType("space")
            "is".split("").forEach(tapChar)
            tapType("space")
            check("an IS stored before the fix is ignored", text() === "It is ", JSON.stringify(text()))
            clearText()
        },
        // Learned words are kept in their own database, not in dconf.
        function () {
            var st = kb.storeLoader.item
            clearText()
            "sailmate".split("").forEach(tapChar)
            tapType("space")
            kb.flush()
            check("a learned word is saved in the database", kb.savedLearned("en").w["sailmate"] === 1,
                  JSON.stringify(kb.savedLearned("en").w["sailmate"]))
            check("nothing is written to dconf", st.learned("en") === "", st.learned("en"))
            // Only what changed is written: a word changed behind theOne's back stays as it is.
            D.save("en", { words: [{ word: "zzother", count: 5, spelling: "" }], pairs: [] })
            "sailmate".split("").forEach(tapChar)
            tapType("space")
            kb.flush()
            var d = kb.savedLearned("en")
            check("a save writes only the changed words", d.w["sailmate"] === 2 && d.w["zzother"] === 5,
                  d.w["sailmate"] + " " + d.w["zzother"])
            check("the pair of words is saved too", (d.b["sailmate"] || {})["sailmate"] === 1, JSON.stringify(d.b["sailmate"]))
            // Learned words come back from the database (a restart).
            reloadLearned()
            clearText()
            "sailm".split("").forEach(tapChar)
        },
        function () {
            var st = kb.storeLoader.item, d
            check("learned words come back after a restart", kb.bar.some(function (b) { return b.text.toLowerCase() === "sailmate" }),
                  JSON.stringify(kb.bar))
            clearText()
            // Words kept in dconf before (0.9.8) are moved into the database once; where the
            // database already has the language's words, it wins.
            st.setLearned("fr", JSON.stringify({ w: { "château": 3 }, f: {}, b: { "le": { "château": 2 } } }))
            st.setLearned("de", JSON.stringify({ w: { "spätzle": 3 }, f: {}, b: {} }))
            kb.migrateLearned()
            d = kb.savedLearned("fr")
            check("words in dconf are moved into the database", d.w["château"] === 3 && d.b["le"]["château"] === 2,
                  JSON.stringify(d))
            check("and dconf is emptied", st.learned("fr") === "" && st.learned("de") === "", st.learned("fr") + st.learned("de"))
            // Like a start: the count reaches Settings straight after the words are moved.
            st.learnedCount = 0
            kb.publishedCount = -1
            kb.flush(true)
            check("the count is published at start, after moving the words", Number(st.learnedCount) === D.count()
                  && D.count() > 0, st.learnedCount + " " + D.count())
            check("the database wins over old dconf words", !kb.savedLearned("de").w["spätzle"]
                  && kb.savedLearned("de").w["mädchen"] > 0, JSON.stringify(kb.savedLearned("de").w))
            // Settings is told the count when the keyboard hides.
            kb.flush(true)
            check("Settings gets the learned-word count", Number(st.learnedCount) === D.count() && D.count() > 2,
                  st.learnedCount + " " + D.count())
            // Forget learned words (Settings counts "forget" up). Emoji counts are separate.
            kb.noteEmoji("\ud83c\udf55")
            kb.noteEmoji("\ud83c\udf55")
            kb.noteEmoji("\ud83d\udc4d")
            var emojiBefore = D.emojiRows().map(function (r) { return r.e + " " + r.n }).sort().join(",")
            st.forget = Number(st.forget) + 1
            check("Forget learned words empties the database", D.count() === 0 && Number(st.learnedCount) === 0,
                  D.count() + " " + st.learnedCount)
            check("Forget leaves the emoji counts",
                  D.emojiRows().map(function (r) { return r.e + " " + r.n }).sort().join(",") === emojiBefore
                  && emojiBefore.indexOf("\ud83c\udf55 2") >= 0,
                  emojiBefore)
            kb.page = "emoji"
            check("the emoji page opens on the ones used most",
                  kb.recentEmoji[0] === "\ud83c\udf55" && kb.recentEmoji[1] === "\ud83d\udc4d" && kb.recentEmoji.length === 2,
                  JSON.stringify(kb.recentEmoji))
            kb.page = "letters"
            "sailm".split("").forEach(tapChar)
        },
        function () {
            check("and the keyboard forgets them too", !kb.bar.some(function (b) { return b.text.toLowerCase() === "sailmate" }),
                  JSON.stringify(kb.bar))
            clearText()
            // A Forget made while the keyboard wasn't running is done at the next start.
            "sailmate".split("").forEach(tapChar)
            tapType("space")
            kb.flush()
            D.setMeta("forget", "old")
            kb.checkForget()
            check("a Forget missed while not running is done at start", D.count() === 0, D.count())
            clearText()
        },
        // Custom keys: a row of the user's keys in place of the suggestion bar.
        function () {
            var st = kb.storeLoader.item
            Clipboard.text = ""
            st.customKeysChars = ", . ,?!x-/"         // spaces and repeats go; at most 6
            st.customKeys = true
            check("custom keys: the row replaces the suggestion bar, six keys",
                  kb.customRow && !kb.barVisible && JSON.stringify(kb.customChars) === '[",",".","?","!","x","-"]',
                  JSON.stringify(kb.customChars) + " " + kb.barVisible)
            clearText()
            "hi".split("").forEach(tapChar)
            tapCustom(0)
            check("a custom key types its character", text() === "Hi,", JSON.stringify(text()))
            tapType("space")
            "dont".split("").forEach(tapChar)
            tapCustom(1)
            check("autocorrect still works (silently) before a custom full stop", text() === "Hi, don't.", JSON.stringify(text()))
            tapCustom(9)
            check("an empty slot types nothing", text() === "Hi, don't.", JSON.stringify(text()))
            // A selection: Cut and Copy on the right.
            clearText()
            MInputMethodQuick.surroundingText = "hello world"
            MInputMethodQuick.cursorPosition = 11
            MInputMethodQuick.anchorPosition = 6
            check("custom keys: a selection gives Cut and Copy on the right",
                  kb.customTargetAt(6.5 * kb.width / 10) === "cut" && kb.customTargetAt(8.5 * kb.width / 10) === "copy", "")
            tapCustom(8)
            check("custom row Copy copies the selection", Clipboard.text === "world" && text() === "hello world" && kb.copiedFlash,
                  JSON.stringify(Clipboard.text))
            tapCustom(6)
            check("custom row Cut removes it", text() === "hello " && Clipboard.text === "world", JSON.stringify(text()))
            MInputMethodQuick.anchorPosition = -1
            loader.item.updateSelection()
            check("with something to paste: the paste chip on the right",
                  kb.customTargetAt(7.5 * kb.width / 10) === "paste", kb.customTargetAt(7.5 * kb.width / 10))
            tapCustom(7)
            check("tapping the paste chip pastes", text() === "hello world", JSON.stringify(text()))
            pressCustom(7)
            kb.chipHeld()        // what the hold timer does
            var cm = kb.clipMenuPanel
            check("holding the paste chip opens its menu", kb.clipMenuOpen && cm.rows === 1, kb.clipMenuOpen + " " + cm.rows)
            kb.moveTouch(12, cm.x + cm.width / 2, cm.y + cm.rowsTop + cm.rowH / 2)
            kb.endTouch(12, cm.x + cm.width / 2, cm.y + cm.rowsTop + cm.rowH / 2, false)
            check("Delete latest copy clears the clipboard", Clipboard.text === "" && text() === "hello world",
                  JSON.stringify(Clipboard.text) + " " + JSON.stringify(text()))
            check("nothing to paste: the right side is empty", kb.customTargetAt(7.5 * kb.width / 10) === "", "")
            // Not on the number pads or the emoji page.
            kb.page = "emoji"
            check("no custom row on the emoji page", !kb.customRow, kb.customRow)
            kb.page = "numpad"
            check("no custom row on the number pad", !kb.customRow, kb.customRow)
            kb.page = "letters"
            st.customKeysChars = "  "
            check("an empty Keys field falls back to the default keys", kb.customChars.join("") === ",.?!'-",
                  JSON.stringify(kb.customChars))
            st.customKeys = false
            check("custom keys off: the suggestion bar is back", !kb.customRow && kb.customChars.length === 0, kb.customRow)
            st.customKeysChars = ",.?!'-"
            clearText()
        },
        function () {
            MInputMethodQuick.appOrientation = 90
        },
        function () {
            var a = MInputMethodQuick.area
            check("landscape area is a side strip of the portrait screen",
                  a && Math.round(a.height) === 2520 && a.width < 1080 * 0.65 && a.width > 300,
                  JSON.stringify(a))
            MInputMethodQuick.appOrientation = 0
            MInputMethodQuick.active = false
        },
        function () {
            var a = MInputMethodQuick.area
            check("hidden keyboard frees the screen", a && a.width === 0 && a.height === 0, JSON.stringify(a))
            // Sailfish: the keyboard opens with the previous field's type (a URL field here),
            // and the real one arrives just after.
            MInputMethodQuick.surroundingText = ""
            MInputMethodQuick.cursorPosition = 0
            MInputMethodQuick.contentType = Maliit.UrlContentType
            MInputMethodQuick.active = true
        },
        function () {
            check("no auto-capital in a URL field", kb.shiftState === 0, kb.shiftState)
            MInputMethodQuick.contentType = Maliit.FreeTextContentType
        },
        function () {
            check("auto-capital once the field turns out to be text", kb.shiftState === 1, kb.shiftState)
            check("suggestions once the field turns out to be text", kb.predictions && kb.bar.length > 0,
                  kb.predictions + " " + JSON.stringify(kb.bar))
            // A passing "auto-capitals off" while the field still allows suggestions.
            kb.shiftState = 0
            MInputMethodQuick.autoCapitalizationEnabled = false
            MInputMethodQuick.autoCapitalizationChanged()
            check("auto-capital survives a passing capitals-off flag", kb.shiftState === 1, kb.shiftState)
            // A field that wants neither (user names, keys) stays lower case.
            MInputMethodQuick.predictionEnabled = false
            MInputMethodQuick.autoCapitalizationChanged()
            check("no auto-capital where the field turns off capitals and suggestions", kb.shiftState === 0, kb.shiftState)
            MInputMethodQuick.predictionEnabled = true
            MInputMethodQuick.autoCapitalizationEnabled = true
            MInputMethodQuick.active = false
            console.log(failures === 0 ? "ALL TESTS PASSED" : failures + " TEST(S) FAILED")
            Qt.quit()
        }
    ]

    Connections {
        target: t.kb
        ignoreUnknownSignals: true
        onCursorStep: t.cursorSteps += direction
        onCursorLine: if (direction < 0) t.linesUp++; else t.linesDown++
        onOpenSettings: t.settingsOpened++
    }

    Timer {
        interval: 600
        repeat: true
        running: true
        onTriggered: {
            if (!t.kb) { console.log("FAIL plugin did not load"); Qt.quit(); return }
            t.steps[t.step++]()
        }
    }
}

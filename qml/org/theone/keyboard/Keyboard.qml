import QtQuick 2.6
import "Layouts.js" as L
import "Predict.js" as P
import "Swipe.js" as S
import "Languages.js" as G
import "LearnedDb.js" as D

// theOne keyboard surface. Knows nothing about Maliit: it emits signals and the
// plugin entry file (theone.qml) forwards them to the input method server.
Rectangle {
    id: kb

    // --- sizing ---------------------------------------------------------------------
    property real maxHeight: 1e6
    readonly property real sx: width / L.REF_W
    // Key size "Wide + Tall": everything 10% taller, nothing wider. Text and icons follow
    // unit (the smaller scale), so they keep their size; taps are measured on sy, so they
    // land as before.
    readonly property real sy: Math.min(sx * (tallKeys ? 1.1 : 1), maxHeight / L.REF_H)
    readonly property real unit: Math.min(sx, sy)
    // The number pads are as tall as the compact layout, as on iOS, plus the strip when it shows.
    readonly property bool padPage: page === "numpad" || page === "phonepad"
    height: Math.round((padPage ? L.COMPACT_H + (padStrip ? L.BAND[0][0] : 0) : compact ? L.COMPACT_H : L.REF_H) * sy)

    // --- look -----------------------------------------------------------------------
    // Style: "off" is the iOS look as is (dark); "silica" draws the same keys the Sailfish
    // way, in the ambience's colours and font over a see-through, dimmed panel.
    // Shapes and sizes never change.
    property var previewAmbience: null   // { mode, light, highlight, dimmer, primary } for the desktop preview
    readonly property string ambienceMode: previewAmbience ? previewAmbience.mode
                                         : store.item ? String(store.item.ambience) : "off"
    readonly property color ambienceColor: previewAmbience ? previewAmbience.highlight
                                         : sailfish.item ? sailfish.item.highlight : "#0a84ff"
    readonly property bool silica: ambienceMode === "silica"
    property alias storeLoader: store   // settings (tests)
    // Key size "wide": every key is drawn 1.5 units bigger on each side (gaps 9 -> 6).
    // Only the drawing changes; touches still go to the nearest key, so the boundary
    // between two keys stays in the middle of the gap.
    readonly property bool wideKeys: previewAmbience && previewAmbience.wide !== undefined ? previewAmbience.wide
                                   : store.item ? store.item.wideKeys === true : false
    readonly property real grow: wideKeys ? 1.5 : 0
    // Tall only comes with Wide (the "Wide + Tall" key size): there is no tall-only size.
    readonly property bool tallKeys: wideKeys && (previewAmbience && previewAmbience.tall !== undefined ? previewAmbience.tall
                                   : store.item ? store.item.tallKeys === true : false)
    // Swipe typing (Settings -> theOne keyboard -> Swipe typing). Off by default.
    readonly property bool swipeEnabled: previewAmbience && previewAmbience.swipe !== undefined ? previewAmbience.swipe
                                       : store.item ? store.item.swipe === true : false
    // Key vibration (Settings -> theOne keyboard). On by default; the system's own
    // touch-vibration setting still decides whether anything vibrates.
    readonly property bool keyVibration: store.item ? store.item.keyVibration !== false : true
    // Compact layout: no strip below the keys; swipe on space switches language.
    readonly property bool compact: previewAmbience && previewAmbience.compact !== undefined ? previewAmbience.compact
                                  : store.item ? store.item.compact === true : false
    readonly property bool showEmoji: previewAmbience && previewAmbience.emoji !== undefined ? previewAmbience.emoji
                                    : store.item ? store.item.emojiKey !== false : true
    readonly property bool themeLight: previewAmbience ? previewAmbience.light
                                     : sailfish.item ? sailfish.item.light : false
    readonly property bool light: silica && themeLight
    readonly property color themePrimary: previewAmbience ? (previewAmbience.primary || (themeLight ? "#000000" : "#ffffff"))
                                        : sailfish.item ? sailfish.item.primary : "#ffffff"
    readonly property color themeDimmer: previewAmbience ? (previewAmbience.dimmer || "#000000")
                                       : sailfish.item ? sailfish.item.dimmer : "#000000"

    function mix(base, c, amount) {
        return Qt.tint(base, Qt.rgba(c.r, c.g, c.b, amount))
    }
    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a)
    }
    function luma(c) {
        return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
    }

    // Sailfish style background (Settings -> Background): 0 = see-through (60%), 100 = solid;
    // unset, the designed 82% (72% in light ambiences). More solid also lifts the keys' glass.
    readonly property real backgroundSetting: previewAmbience && previewAmbience.background !== undefined
                                              ? previewAmbience.background
                                              : store.item ? Number(store.item.background) : -1
    readonly property real panelAlpha: backgroundSetting >= 0 && backgroundSetting <= 100
                                       ? 0.6 + 0.4 * backgroundSetting / 100 : (light ? 0.72 : 0.82)
    color: silica ? alpha(themeDimmer, panelAlpha) : "#1f1f1f"
    // An opaque version of the background, for things drawn on top (emoji icon details).
    readonly property color solidColor: silica ? mix(themeDimmer, themePrimary, 0.12) : color
    // Sailfish style: keys are a hint of glass with Silica-like edges (top and bottom
    // edges bright in the middle and fading to the corners, like Silica's Separator;
    // the sides faint). Function keys have no glass and dimmer edges and labels.
    readonly property color keyColor: silica ? alpha(themePrimary, 0.06 + 0.06 * Math.max(0, (panelAlpha - 0.82) / 0.18)) : "#434343"
    readonly property color keyEdgeColor: alpha(themePrimary, light ? 0.45 : 0.55)
    readonly property color fnEdgeColor: alpha(themePrimary, light ? 0.26 : 0.32)
    readonly property color keySideColor: alpha(themePrimary, 0.08)
    readonly property color secondaryTextColor: silica ? alpha(themePrimary, light ? 0.62 : 0.64) : "#ffffff"
    // The same, solid, for icons painted with their own details (the emoji face).
    readonly property color secondarySolidColor: silica ? mix(themeDimmer, themePrimary, light ? 0.62 : 0.64) : "#ffffff"
    // Edges are about one reference pixel, so they keep their weight on dense screens.
    readonly property real edgeWidth: Math.max(1, Math.round(unit))
    // The return key is tinted with the highlight colour, solid only for the app's Go/Send.
    readonly property color returnTintColor: alpha(ambienceColor, light ? 0.12 : 0.18)
    readonly property color returnEdgeColor: alpha(ambienceColor, 0.7)
    // Menus (globe languages, accents): the item under the finger is tinted, as in
    // Silica menus, with its text in the highlight colour; Classic fills it solid.
    readonly property color menuPickColor: silica ? alpha(ambienceColor, light ? 0.10 : 0.16) : accentColor
    readonly property color menuPickTextColor: silica ? ambienceColor : accentTextColor
    readonly property color keyPressedColor: silica ? alpha(ambienceColor, 0.45) : "#6b6b6b"
    readonly property color textColor: silica ? themePrimary : "#ffffff"
    readonly property color accentColor: silica ? ambienceColor : "#0a84ff"
    readonly property color accentTextColor: luma(accentColor) > 0.62 ? "#000000" : "#ffffff"
    readonly property color barHighlightColor: silica ? alpha(ambienceColor, 0.4) : keyColor
    readonly property color barHighlightTextColor: silica ? ambienceColor : textColor
    readonly property color separatorColor: silica ? alpha(themePrimary, 0.25) : "#4f4f4f"
    readonly property color popupBorderColor: silica ? alpha(ambienceColor, 0.8) : "#2a2a2a"
    // The letter balloon has to be solid to cover the keys under it.
    // Only lightly tinted, so highlight-coloured text on it (the balloon's letter, the
    // picked menu item) stays readable in every ambience.
    readonly property color popupColor: silica ? mix(themeDimmer, ambienceColor, 0.12) : keyColor
    readonly property string themeFont: previewAmbience ? (previewAmbience.font || "")
                                      : sailfish.item ? sailfish.item.fontFamily : ""
    // Settings -> "Sailfish font": off keeps Inter in the Sailfish style too.
    readonly property bool useThemeFont: previewAmbience ? previewAmbience.font !== undefined
                                       : store.item ? store.item.themeFont !== false : true
    readonly property string fontFamily: silica && useThemeFont && themeFont !== "" ? themeFont
                                       : inter.status === FontLoader.Ready ? inter.name : ""
    FontLoader { id: inter; source: "fonts/Inter-Regular.ttf" }

    // --- state ----------------------------------------------------------------------
    property string page: "letters"        // letters | numbers | symbols | emoji
    // Emoji search: the letter keys type into searchText (not the app) and the
    // suggestion bar shows the search field and the matching emoji.
    property bool emojiSearch: false
    property string searchText: ""
    readonly property var searchResults: emojiSearch ? L.searchEmoji(searchText, 60, language) : []
    // Emoji tapped most, rebuilt when the emoji page opens. Empty until the first one.
    property var recentEmoji: []
    onPageChanged: {
        if (page !== "emoji")
            return
        emojiSearch = false
        recentEmoji = L.topEmoji(D.emojiRows())
        if (recentEmoji.length > 0)
            emojiGrid.positionViewAtIndex(0, GridView.Beginning)
    }
    property int shiftState: 0             // 0 off, 1 next letter, 2 caps lock
    property bool autoShifted: false
    property bool trackpad: false
    property string actionLabel: ""
    property bool actionHighlighted: false
    property bool actionEnabled: true

    // Languages (Settings -> theOne keyboard -> Languages): the ones turned on, in the
    // user's order, and the one in use. With two or more the globe key switches.
    property var previewLanguages: null   // desktop preview: ["en", "de"]
    readonly property var languages: previewLanguages ? previewLanguages
                                   : store.item ? G.parseList(store.item.languages) : ["en"]
    readonly property bool multiLang: languages.length > 1
    property string language: "en"
    onLanguagesChanged: if (languages.indexOf(language) < 0) setLanguage(languages[0])
    readonly property string apostrophe: G.get(language).apostrophe || "'"
    property bool pasting: false          // pasted text reaches the app as it is
    // The language's apostrophe in what reaches the app, and on screen; inside the keyboard it stays '.
    function forApp(t) {
        return apostrophe === "'" || pasting ? t : t.replace(/'/g, apostrophe)
    }

    // Dictation (the theone-keyboard-voice package): the mic key shows where a voice model is
    // installed for the language in use (theone-voice lists them in dconf). Not in password
    // fields. The plugin talks to the voice service.
    property var previewVoice: null        // desktop preview and tests: ["en"]
    readonly property var voiceModels: previewVoice ? previewVoice
                                     : store.item ? String(store.item.voiceModels).split(",") : []
    property bool voiceMissing: false      // the service did not answer: no mic key until restart
    readonly property bool micKey: voiceModels.indexOf(language) >= 0 && !voiceMissing && !hiddenText
    property string voiceState: ""         // "" | starting | listening | stopping
    property string voiceNote: ""          // the bar's line while dictating, or why it stopped
    property bool voiceDot: false          // the last phrase typed ends in a full stop the next may continue
    signal voiceStart(string lang)
    signal voiceStop()

    // The mic key: start, or stop (the phrase being spoken still comes).
    function toggleVoice() {
        if (emojiSearch)
            return
        if (voiceState === "stopping") {
            voiceStopped("")              // the service never said it stopped
            return
        }
        if (voiceState !== "") {
            stopVoice()
            return
        }
        resetWord()
        voiceDot = false
        voiceState = "starting"
        voiceNote = "Starting\u2026"
        voiceNoteTimer.stop()
        voiceStart(language)
    }
    function stopVoice() {
        if (voiceState === "" || voiceState === "stopping")
            return
        voiceState = "stopping"
        voiceStop()
    }
    // From the plugin: the microphone is on; a phrase's text; dictation ended (tap, silence,
    // or "error: ..."); the service is not there.
    function voiceListening() {
        if (voiceState === "starting") {
            voiceState = "listening"
            voiceNote = "Listening\u2026"
        }
    }
    // joined: it followed a short pause. Each phrase is recognised on its own, so the model
    // ends the one before with a full stop and starts this one with a capital: after a short
    // pause that full stop becomes a comma, and a small first word ("and", "the") goes lower
    // case. Other words keep their capital: English has no list of names to check against.
    readonly property var voiceSmallWords: ["a", "an", "and", "as", "at", "because", "but", "by",
        "for", "from", "if", "in", "into", "it", "its", "my", "nor", "of", "on", "or", "our",
        "so", "that", "the", "their", "then", "this", "to", "when", "which", "while", "with",
        "your"]
    function voicePhrase(text, joined) {
        if (text === "")
            return
        voiceListening()
        dropSelection()
        lastEditTime = Date.now()
        syncTimer.restart()
        if (joined === true && voiceDot && /\.$/.test(recent)) {
            var first = /^([A-Za-z]+)([\s\S]*)$/.exec(text)
            if (first && voiceSmallWords.indexOf(first[1].toLowerCase()) >= 0)
                text = first[1].toLowerCase() + first[2]
            commit(", " + text, -1, 1)
            recent = (recent.slice(0, -1) + ", " + text).slice(-4)
        } else {
            var lead = recent !== "" && !/\s$/.test(recent) ? " " : ""
            commit(lead + text, 0, 0)
            recent = (recent + lead + text).slice(-4)
        }
        voiceDot = /[^.]\.$/.test(text)
        resetWord()
        var m = /([A-Za-z\u00C0-\u024F\u0400-\u04FF']+)[\s,;:]*$/.exec(text)
        prevWord = /[.!?]$/.test(text) || !m ? "" : m[1]
        lastSpaceTime = 0
        if (shiftState === 1) {
            shiftState = 0
            autoShifted = false
        }
    }
    function voiceStopped(reason) {
        voiceState = ""
        voiceNote = /^error: /.test(reason) ? "Voice: " + reason.slice(7) : ""
        if (voiceNote !== "")
            voiceNoteTimer.restart()
    }
    // The service is not installed (any more): forget its models, so the mic key goes.
    function voiceUnavailable() {
        voiceMissing = true
        if (store.item)
            store.item.voiceModels = ""
        voiceStopped("error: not installed")
    }
    property var langMenuKey: null        // the key whose hold menu is open (globe, emoji or 123)
    property int langMenuIndex: 0         // 0: Keyboard Settings…, then the languages; -1: none
    // The hold menu, as on iOS: "Keyboard Settings…" on top; the globe's adds the languages.
    readonly property var menuItems: ["settings"].concat(langMenuKey && langMenuKey.type === "globe" ? languages : [])
    // The key that opens it: the globe, or where there is none (compact, one language) the
    // emoji key, or with that hidden too, 123. Those two show only Keyboard Settings….
    function opensMenu(k) {
        if (!k || emojiSearch)
            return false
        if (k.type === "globe")
            return true
        var has = function (ty) { return keys.some(function (x) { return x.type === ty }) }
        if (k.type === "emoji")
            return !has("globe")
        return k.type === "mode" && k.row === 3 && !k.pad && !has("globe") && !has("emoji")
    }

    readonly property var keys: L.keysFor(page === "emoji" ? "letters" : page, language, multiLang, compact, showEmoji, padStrip, micKey)
    property var pressedIndexes: []
    property var popupKey: null
    property var accentKey: null
    property int accentIndex: 0

    // --- output ---------------------------------------------------------------------
    signal commit(string text, int replaceStart, int replaceLength)
    signal backspace()
    signal actionKey()
    signal cursorStep(int direction)
    signal cursorLine(int direction)  // trackpad: -1 up a line, 1 down
    signal openSettings()             // "Keyboard Settings…" in the hold menu
    property alias holdMenuPanel: langMenu   // for the tests
    property alias slideMenuTimer: slideMenuTimer   // for the tests
    property alias clipMenuPanel: clipMenu          // for the tests
    property alias keyPopupItem: keyPopup           // for the tests
    property alias accentPopupItem: accentPopup     // for the tests
    signal contextWanted()          // asks the plugin to call syncContext() with fresh text

    // --- suggestions ----------------------------------------------------------------
    property bool predictions: true
    property string word: ""          // letters of the word being typed
    property string prevWord: ""      // the word before it, for next-word predictions
    property bool brokenWord: false   // cursor sits in a token we don't predict (abc1|, mid-word)
    property bool sentenceStart: true
    property string rejected: ""      // a word the user undid the correction of
    property var lastCorrection: null // { original, corrected, sep, prev } until the next key
    property double lastEditTime: 0
    property var bar: []              // [{ text, quoted, auto }]
    property int barPressed: -1
    // The bar also shows where suggestions are off, when there is something to paste.
    readonly property bool barVisible: !customRow && ((predictions || chipText !== "" || hasSelection || voiceNote !== "")
                                       && page !== "emoji" && !emojiSearch && !padPage
                                       || padStrip)
    // Custom keys (Settings -> Custom keys): a row of the user's own keys in place of the
    // suggestion bar. Suggestions are not shown, but autocorrect still works. The right side
    // keeps Cut and Copy (while text is selected) or the paste chip (with something to paste).
    readonly property bool customKeysOn: store.item ? store.item.customKeys === true : false
    // Auto-Correction (Settings, on by default). Off: space and punctuation never replace a
    // tapped word; suggestions still show, none marked as the automatic pick. Swiped words
    // are never corrected anyway (the swipe picks the word), so swiping is the same either way.
    readonly property bool autoCorrect: store.item ? store.item.autoCorrect !== false : true
    readonly property var customChars: customKeysOn && store.item ? customCharsFor(String(store.item.customKeysChars)) : []
    // An empty Keys field falls back to the default keys, so the row is never blank.
    function customCharsFor(s) {
        var c = normalizeCustom(s)
        return c.length > 0 ? c : normalizeCustom(",.?!'-")
    }
    readonly property bool customRow: customKeysOn && !padPage && page !== "emoji" && !emojiSearch && voiceNote === ""
    property string customPressed: ""     // the custom-row target under a finger: c0..c5, cut, copy, paste
    // Up to 6 single characters; spaces are ignored and a repeated character counts once.
    function normalizeCustom(s) {
        var out = [], m = s.match(/[\uD800-\uDBFF][\uDC00-\uDFFF]|[^\s]/g) || []
        for (var i = 0; i < m.length && out.length < 6; ++i)
            if (out.indexOf(m[i]) < 0)
                out.push(m[i])
        return out
    }
    // Ten slots across: the custom keys in the first six; Cut | Copy (two slots each) or the
    // paste chip (four slots) in the rest.
    function customTargetAt(px) {
        var slot = Math.floor(px / (width / 10))
        if (slot < 0 || slot > 9)
            return ""
        if (slot < 6)
            return slot < customChars.length ? "c" + slot : ""
        if (hasSelection)
            return hiddenText ? "" : slot < 8 ? "cut" : "copy"
        return chipText !== "" ? "paste" : ""
    }
    // Number pads: the strip shows only while there is something to paste or a selection.
    // It stays while digits are typed, so the pad does not jump.
    readonly property bool padStrip: padPage && (chipText !== "" || hasSelection)
    // Paste chip: the clipboard's text, offered in the bar's left slot while no word is being
    // typed. On Sailfish the keyboard is where you paste. Tap: paste. Swipe: paste and delete.
    // Hold: a menu (the recent copies with Clipboard history on, else Delete latest copy).
    property var previewClipboard: null   // desktop preview: the clipboard's text
    readonly property string clipboardText: previewClipboard !== null ? String(previewClipboard)
                                          : clipboard.item ? clipboard.item.text : ""
    // What the chip pastes: the clipboard, or with Clipboard history on and the clipboard
    // empty, the newest copy in the history (not the one just cleared, see clipGone).
    readonly property string chipText: {
        if (clipboardText !== "" || hiddenText || clipLimit < 2)
            return clipboardText
        for (var i = 0; i < clipHistory.length; ++i)
            if (clipHistory[i] !== clipGone)
                return String(clipHistory[i])
        return ""
    }
    readonly property bool pasteChip: chipText !== "" && page !== "emoji" && !emojiSearch
                                      && (padPage || (word === "" && !brokenWord && !swiping)) && !hasSelection
    // Edit bar: while the app has text selected, the bar is Cut | Copy | Paste, as in iOS's
    // edit menu. The plugin reports the selected text (empty when there is none).
    property string selectedText: ""
    readonly property bool hasSelection: selectedText !== ""
    // Typing replaces a selection, so no word is in progress: otherwise the letters typed
    // would be added to the selected word and autocorrect could delete text in front.
    onHasSelectionChanged: if (hasSelection) resetWord()
    // Copy changes nothing on screen, so its button reads "Copied ✓" for a moment.
    property bool copiedFlash: false
    onSelectedTextChanged: copiedFlash = false

    // Our own typing, deleting or pasting replaces the selection. Forget it now rather than
    // when the app reports back, so fast typing is not still treated as over a selection.
    // Returns whether there was one.
    function dropSelection() {
        if (!hasSelection)
            return false
        selectedText = ""
        resetWord()
        return true
    }
    // Paste in the edit bar. Off: Sailfish copies what is selected, so Paste would only put
    // the selection back. Turn on where selecting does not copy.
    property bool editPaste: false
    readonly property bool editBar: hasSelection && page !== "emoji" && !emojiSearch

    // Clipboard history (issue #3): the last copies the keyboard saw, newest first, for the
    // Paste chip's hold menu. Settings: 1 is off, 2-5 how many. In memory only: never saved,
    // gone when the keyboard restarts. The keyboard only sees the clipboard while it is open,
    // so of copies made while it is closed only the latest is kept (when it opens).
    readonly property int clipLimit: store.item ? Math.max(1, Math.min(5, Math.round(Number(store.item.clipHistory)) || 1)) : 1
    property var clipHistory: []
    property real clipTime: 0             // when clipHistory[0] came in
    property bool clipMenuOpen: false     // the chip is held and its list is showing
    property int clipMenuIndex: -1        // the row under the finger, -1 for none
    // Holding the chip always opens a menu. With the history on, outside password fields:
    // the copies, then Clear clipboard. Otherwise (history off, or a password field: no
    // copies shown there) one row, Delete latest copy.
    readonly property bool clipMenuFull: clipLimit > 1 && !hiddenText
    onClipLimitChanged: clipHistory = clipLimit > 1 ? clipHistory.slice(0, clipLimit) : []
    onClipboardTextChanged: {
        if (clipboardText !== "") {
            clipEmpty.stop()
            clipSeen = clipboardText
            clipGone = ""
            selfClear = false
            noteClip(clipboardText)
        } else if (selfClear) {
            selfClear = false          // theOne emptied it (Clear clipboard, Delete latest copy)
            clipSeen = ""
        } else if (clipSeen !== "") {
            clipGone = clipSeen        // another app emptied it: wait to see that it stays empty
            clipEmpty.restart()
        }
    }
    // Another app emptying the clipboard (a password app clears it after a while): the copy
    // that was on it leaves the history too, so theOne keeps nothing the system let go of.
    // It counts once the clipboard has stayed empty for a second; opening the keyboard
    // empties it only for a moment.
    property string clipSeen: ""          // the last text seen on the clipboard
    property string clipGone: ""          // emptied by another app, about to leave the history
    property bool selfClear: false        // theOne is emptying the clipboard itself
    function clipEmptied() {
        if (clipboardText !== "")
            return                     // filled again: it was only for a moment
        if (clipGone !== "") {
            var i = clipHistory.indexOf(clipGone)
            if (i >= 0) {
                var h = clipHistory.slice()
                h.splice(i, 1)
                clipHistory = h
            }
        }
        clipGone = ""
        clipSeen = ""
    }
    // Selecting in Sailfish copies as the selection grows ("hello", then "hello there"), and
    // the clipboard empties for a moment in between: keep only what the selection ended as.
    function noteClip(text) {
        if (clipLimit < 2 || hiddenText || text === "")
            return
        var now = Date.now()
        var h = clipHistory.slice()
        if (h.length > 0 && now - clipTime < 3000 && (text.indexOf(h[0]) >= 0 || h[0].indexOf(text) >= 0))
            h.shift()
        var i = h.indexOf(text)
        if (i >= 0)
            h.splice(i, 1)
        h.unshift(text)
        clipHistory = h.slice(0, clipLimit)
        clipTime = now
    }
    // The chip held (the timer, or a test): its menu.
    function chipHeld() {
        clipMenuOpen = true
        clipMenuIndex = -1
    }
    // Let go on a row of the menu: paste that copy, Clear clipboard (the history and the
    // clipboard), or Delete latest copy.
    function clipMenuPick() {
        var i = clipMenuIndex
        clipMenuOpen = false
        clipMenuIndex = -1
        if (i < 0)
            return
        if (!clipMenuFull) {
            deleteLatest()
        } else if (i >= clipHistory.length) {
            clipHistory = []
            clearClipboard()
        } else {
            pasteText(clipHistory[i])
        }
    }
    // Swipe the chip: paste once. The copy is pasted, then deleted from the clipboard and
    // from the history (for a password: it is left nowhere).
    property bool chipSwiped: false
    function pasteOnce() {
        if (chipText === "")
            return
        pasteText(chipText)
        deleteLatest()
    }
    // The latest copy (what the chip pastes), out of the clipboard and the history. The next
    // copy in the history goes back on the clipboard, so it is the latest one now.
    function deleteLatest() {
        var text = chipText
        if (text === "")
            return
        var i = clipHistory.indexOf(text)
        if (i >= 0) {
            var h = clipHistory.slice()
            h.splice(i, 1)
            clipHistory = h
        }
        if (clipboardText === text) {
            if (clipHistory.length > 0 && clipLimit > 1)
                setClipboard(String(clipHistory[0]))
            else
                clearClipboard()
        }
    }
    readonly property real chipSwipe: 40   // reference units sideways for a swipe, not a tap
    function clipPreviewOf(text) {
        return text.slice(0, 200).replace(/\s+/g, " ").trim()
    }
    // The chip's one-line preview. None in password fields (a copied password would show):
    // there, a hint for the swipe. Only the start is cleaned up, so a huge clipboard costs
    // nothing.
    property bool hiddenText: false
    // An address or search field (the browser's): no suggestions, but swipe typing works.
    property bool urlField: false
    readonly property string clipPreview: hiddenText ? "Swipe: paste & delete"
                                        : chipText.slice(0, 200).replace(/\s+/g, " ").trim()
    readonly property color clearColor: silica ? ambienceColor : "#ff9f0a"
    // Swiping needs the word list, so not in password, URL, e-mail or number fields.
    readonly property bool canSwipe: swipeEnabled && (predictions || urlField) && page === "letters" && !emojiSearch
    property var swiped: null         // { text, items } the word a swipe just wrote, until it is finished
    property bool swiping: false
    readonly property real barHeight: L.BAND[0][0] * sy

    onWordChanged: barTimer.restart()
    onSwipeEnabledChanged: if (swipeEnabled) indexTimer.restart()
    Timer { id: indexTimer; interval: 300; onTriggered: S.buildIndex() }
    onPrevWordChanged: barTimer.restart()
    onBrokenWordChanged: barTimer.restart()
    onPredictionsChanged: barTimer.restart()
    onSentenceStartChanged: barTimer.restart()

    // Local memory of what was just typed, for double-space and auto-capitals when the
    // editor does not report its text.
    property string recent: ""
    property double lastSpaceTime: 0
    property double lastShiftTime: 0

    function reset() {
        page = "letters"
        emojiSearch = false
        searchText = ""
        shiftState = 0
        autoShifted = false
        recent = ""
        trackpad = false
        resetWord()
        prevWord = ""
        endAllTouches()
    }

    function resetWord() {
        swiped = null
        word = ""
        brokenWord = false
        rejected = ""
        lastCorrection = null
    }

    function isLetter(c) {
        return c.length === 1 && c.toLowerCase() !== c.toUpperCase()
    }

    // The plugin reports the text around the cursor. Our own typing is tracked locally,
    // because the editor's echo can lag behind fast typing; we only adopt the editor's
    // view when we have not typed for a moment (or when asked to, force).
    function syncContext(before, after, force) {
        if (!force && Date.now() - lastEditTime < 400) {
            syncTimer.restart()
            return
        }
        if (hasSelection) {
            resetWord()
            return
        }
        if (apostrophe !== "'") {
            before = before.split(apostrophe).join("'")
            if (after)
                after = after.split(apostrophe).join("'")
        }
        var run = /\S*$/.exec(before)[0]
        var tok = /[A-Za-z\u00C0-\u024F\u0400-\u04FF']*$/.exec(run)[0].replace(/^'+/, "")
        var glued = tok.length < run.length
                && /[0-9A-Za-z\u00C0-\u024F\u0400-\u04FF@#_&$%*+=<>\\\/]/.test(run.charAt(run.length - tok.length - 1))
        var broken = glued || /^[0-9A-Za-z\u00C0-\u024F\u0400-\u04FF]/.test(after || "")
        recent = before.slice(-4)
        var newWord = broken ? "" : tok
        if (newWord === word && broken === brokenWord)
            return
        word = newWord
        brokenWord = broken
        rejected = ""
        lastCorrection = null
        swiped = null
        var pm = /([A-Za-z\u00C0-\u024F\u0400-\u04FF']+)[\s,;:]*$/.exec(before.slice(0, before.length - run.length))
        prevWord = pm ? pm[1] : ""
    }

    function updateBar() {
        if (!predictions || padPage) {
            bar = []
            return
        }
        P.init()
        var items = []
        if (brokenWord) {
            items = []
        } else if (swiped && word === swiped.text) {
            // After a swipe: the word it wrote (highlighted) and the next best guesses.
            for (var a = 0; a < swiped.items.length && a < 3; ++a)
                items.push({ text: swiped.items[a], quoted: false, auto: a === 0 })
        } else if (word !== "") {
            var s = P.suggest(word)
            var auto = word === rejected || !autoCorrect ? "" : s.auto
            items.push({ text: word, quoted: true, auto: false })
            for (var i = 0; i < s.items.length && items.length < 3; ++i)
                items.push({ text: s.items[i], quoted: false, auto: auto !== "" && s.items[i] === auto })
        } else {
            var n = P.next(prevWord, sentenceStart)
            for (var j = 0; j < n.length; ++j)
                items.push({ text: n[j], quoted: false, auto: false })
        }
        bar = items
        if (debug)
            log("bar " + JSON.stringify(items.map(function (it) { return it.text })))
    }

    // What the bar shows in a slot (0-2): the paste chip, then the suggestions.
    function slotItem(slot) {
        if (voiceNote !== "")
            return null
        if (editBar) {
            var e = editItems()
            return slot < e.length ? e[slot] : null
        }
        if (pasteChip && slot === 0)
            return { paste: true, auto: false }
        var i = slot - (pasteChip ? 1 : 0)
        return bar.length > i ? bar[i] : null
    }

    // No Cut or Copy out of a password field.
    function editItems() {
        var e = []
        if (!hiddenText) {
            e.push({ text: "Cut", edit: "cut", quoted: false, auto: false })
            e.push({ text: copiedFlash ? "Copied \u2713" : "Copy", edit: "copy", quoted: false, auto: false })
        }
        if (editPaste && clipboardText !== "")
            e.push({ text: "Paste", edit: "paste", quoted: false, auto: false })
        return e
    }

    // Copy writes the selection to the clipboard ourselves (Ctrl+C does not copy in
    // Sailfish apps); Cut then deletes it with Backspace; Paste replaces it.
    function editAction(what) {
        if (what === "paste") {
            pasteClipboard()
            return
        }
        var sel = selectedText
        if (sel === "" || hiddenText)
            return
        setClipboard(sel)
        if (what === "copy") {
            copiedFlash = true
            copiedTimer.restart()
        }
        if (what === "cut") {
            lastEditTime = Date.now()
            syncTimer.restart()
            dropSelection()
            backspace()
            lastSpaceTime = 0
        }
    }

    function setClipboard(text) {
        if (previewClipboard !== null)
            previewClipboard = text
        else if (clipboard.item)
            clipboard.item.set(text)
    }

    function pasteClipboard() {
        pasteText(chipText)
    }

    function pasteText(text) {
        if (text === "")
            return
        lastEditTime = Date.now()
        syncTimer.restart()
        dropSelection()
        pasting = true
        commit(text, 0, 0)
        pasting = false
        resetWord()
        prevWord = ""
        recent = text.slice(-4)
        lastSpaceTime = 0
        if (shiftState === 1) {
            shiftState = 0
            autoShifted = false
        }
    }

    function clearClipboard() {
        if (clipboardText !== "")
            selfClear = true
        if (previewClipboard !== null)
            previewClipboard = ""
        else if (clipboard.item)
            clipboard.item.clear()
    }

    // Finish the current word with sep (" ", ".", "" for return), applying autocorrect.
    function endWord(sep) {
        lastEditTime = Date.now()
        syncTimer.restart()
        var typed = brokenWord ? "" : word
        var result = typed
        var wasSwiped = swiped !== null && typed === swiped.text
        swiped = null
        var auto = (predictions && autoCorrect && typed !== "" && typed !== rejected && !wasSwiped)
                   ? P.suggest(typed).auto : ""
        if (auto !== "" && auto !== typed) {
            commit(auto + sep, -typed.length, typed.length)
            lastCorrection = { original: typed, corrected: auto, sep: sep, prev: prevWord }
            result = auto
        } else {
            if (sep !== "")
                commit(sep, 0, 0)
            lastCorrection = null
        }
        // With Auto-Correction off, a typo the engine would have fixed is not learned: learned
        // words are never corrected, so it would stay uncorrected once Auto-Correction is back on.
        var fixTo = !autoCorrect && predictions && typed !== "" && typed !== rejected && !wasSwiped
                    ? P.suggest(typed).auto : ""
        var wouldFix = fixTo !== "" && fixTo !== typed
        if (predictions && typed !== "" && !wouldFix) {
            P.learn(result, prevWord, typed === rejected)
            saveTimer.restart()
        }
        recent = (recent.slice(0, Math.max(0, recent.length - typed.length)) + result + sep).slice(-4)
        if (typed !== "")
            prevWord = result
        if (/[.!?]/.test(sep))
            prevWord = ""
        word = ""
        rejected = ""
        brokenWord = false
    }

    function pickSuggestion(i) {
        var it = bar[i]
        if (!it)
            return
        lastEditTime = Date.now()
        syncTimer.restart()
        var typed = brokenWord ? "" : word
        var lead = (typed === "" && recent !== "" && !/\s$/.test(recent)) ? " " : ""
        commit(lead + it.text + " ", -typed.length, typed.length)
        if (predictions) {
            P.learn(it.text, prevWord, it.quoted)
            saveTimer.restart()
        }
        prevWord = it.text
        swiped = null
        word = ""
        rejected = ""
        brokenWord = false
        lastCorrection = null
        recent = (it.text + " ").slice(-4)
        lastSpaceTime = 0
        if (shiftState === 1) {
            shiftState = 0
            autoShifted = false
        }
    }

    // The learned-word count Settings was last told (dconf): updated when the keyboard hides.
    property int publishedCount: -1

    // Diagnostics, off unless `theone-keyboard debug on`. Shows up in the journal.
    readonly property bool debug: store.item ? store.item.debug === true : false
    function log(msg) {
        if (debug)
            console.warn("theOne: " + msg)
    }

    // Write the words learned since the last save (every few seconds while typing, and on
    // a language switch). publish: also tell Settings the count (when the keyboard hides;
    // a dconf write, so not on every save).
    function flush(publish) {
        if (store.item && P.dirty)
            D.save(language, P.takeChanges())
        if (publish && store.item) {
            var n = D.count()
            if (n !== publishedCount) {
                publishedCount = n
                if (Number(store.item.learnedCount) !== n)
                    store.item.learnedCount = n
            }
        }
    }

    function loadLearned() {
        P.load(D.load(language))
    }

    // Learned words kept in dconf until 0.9.8: into the database, then out of dconf.
    function migrateLearned() {
        for (var i = 0; i < G.ORDER.length; ++i) {
            var v = store.item.learned(G.ORDER[i])
            if (v !== "" && D.importJson(G.ORDER[i], v))
                store.item.setLearned(G.ORDER[i], "")
        }
    }

    // Settings -> Forget remembered words counts /apps/theone-keyboard/forget up. The database
    // remembers the last request handled, so one made while the keyboard wasn't running
    // is handled at the next start.
    function checkForget() {
        var f = String(store.item.forget), seen = D.getMeta("forget")
        if (seen === "")
            D.setMeta("forget", f)                // a new database: nothing to forget
        if (seen === "" || f === seen)
            return
        D.clear()
        D.setMeta("forget", f)
        P.forgetAll()
        publishedCount = 0
        if (Number(store.item.learnedCount) !== 0)
            store.item.learnedCount = 0
        updateBar()
    }

    // A language's learned words as saved (tests).
    function savedLearned(code) {
        flush()
        return D.load(code)
    }

    // Other languages' word lists and emoji names are loaded on first use (lang/<code>.qml).
    function loadLanguage(code) {
        if (P.hasData(code))
            return true
        var c = Qt.createComponent("lang/" + code + ".qml")
        if (c.status !== Component.Ready) {
            console.warn("theOne: no data for language " + code + ": " + c.errorString())
            return false
        }
        var o = c.createObject(kb)
        P.register(code, o.words())
        L.registerEmojiNames(code, o.emoji())
        o.destroy()
        return true
    }

    // Switch to another language: its keys, words and learned words. force: load the
    // learned words even if the language is already the one in use (start-up).
    function setLanguage(code, force) {
        if (!G.valid(code) || (code === language && !force) || !loadLanguage(code))
            return
        flush()
        endAllTouches()
        resetWord()
        P.use(code)
        language = code
        loadLearned()
        if (store.item && String(store.item.language) !== code)
            store.item.language = code
        log("language " + code)
        barTimer.restart()
        if (swipeEnabled)
            indexTimer.restart()
    }

    function nextLanguage() { stepLanguage(1) }
    function stepLanguage(d) {
        var i = languages.indexOf(language), n = languages.length
        setLanguage(languages[((i + d) % n + n) % n])
    }

    // Called by the plugin when the editor's text/cursor changes.
    function applyAutoCaps(atSentenceStart) {
        if (shiftState === 2)
            return
        sentenceStart = atSentenceStart
        if (atSentenceStart && shiftState === 0) {
            shiftState = 1
            autoShifted = true
        } else if (!atSentenceStart && shiftState === 1 && autoShifted) {
            shiftState = 0
            autoShifted = false
        }
    }

    // Write the word a swipe drew. points: the finger's path in reference units.
    function swipeWord(points) {
        lastEditTime = Date.now()
        syncTimer.restart()
        var overSelection = dropSelection()
        if (word !== "" && !brokenWord)
            endWord(" ")              // the word before it (typed or swiped) is finished
        var res = S.decode(points, prevWord, 4)
        log("swipe " + points.length + " points -> " + JSON.stringify(res.map(function (r) { return r.w })))
        if (res.length === 0)
            return
        // Upper case with caps lock, a capital after shift or at a sentence start.
        var cap = shiftState === 2 ? "AA" : shiftState === 1 ? "A" : ""
        var items = res.map(function (r) { return P.display(r.w, cap) })
        var lead = !overSelection && /[0-9A-Za-z\u00C0-\u024F\u0400-\u04FF.,!?;:)]$/.test(recent) ? " " : ""
        commit(lead + items[0], 0, 0)
        lastCorrection = null
        rejected = ""
        brokenWord = false
        swiped = { text: items[0], items: items.slice(0, 3) }
        word = items[0]
        recent = (recent + lead + items[0]).slice(-4)
        lastSpaceTime = 0
        if (shiftState === 1) {
            shiftState = 0
            autoShifted = false
        }
        updateBar()
    }

    function labelFor(k) {
        if (k.type !== "char")
            return ""
        return (page === "letters" && shiftState > 0 && !emojiSearch) ? k.ch.toUpperCase() : k.ch
    }

    function startEmojiSearch() {
        searchText = ""
        page = "letters"
        emojiSearch = true
    }

    // A tap in the grid or the search. The most-used group picks it up next time the page opens.
    function noteEmoji(e) {
        D.noteEmoji(e)
    }

    // Leave the search: Done goes on to typing, the emoji key back to the emoji page.
    function endEmojiSearch(toPage) {
        emojiSearch = false
        searchText = ""
        page = toPage
    }

    // direct: write t to the app even while searching (a picked emoji).
    function typeText(t, direct) {
        if (emojiSearch && !direct) {
            searchText = (searchText + t.toLowerCase()).slice(0, 40)
            return
        }
        dropSelection()
        lastEditTime = Date.now()
        syncTimer.restart()
        lastCorrection = null
        // Punctuation finishes a swiped word (endWord); anything else makes it the user's own.
        if (swiped && !/^[.,!?;:)"]$/.test(t))
            swiped = null
        if (isLetter(t) || (t === "'" && word !== "")) {
            if (word === "" && /[0-9A-Za-z\u00C0-\u024F\u0400-\u04FF]$/.test(recent))
                brokenWord = true
            commit(t, 0, 0)
            if (!brokenWord)
                word += t
        } else if (/^[.,!?;:)"]$/.test(t) && word !== "") {
            endWord(t)
            recent = recent.slice(0, -1)    // endWord already added t
        } else {
            commit(t, 0, 0)
            word = ""
            rejected = ""
            brokenWord = /[0-9@#_&$%*+=<>\\\/]/.test(t)
            if (/[.!?]/.test(t))
                prevWord = ""
        }
        recent = (recent + t).slice(-4)
        if (shiftState === 1) {
            shiftState = 0
            autoShifted = false
        }
    }

    function typeSpace() {
        if (emojiSearch) {
            if (searchText !== "" && !/ $/.test(searchText))
                searchText += " "
            return
        }
        if (dropSelection()) {
            // The space replaces the selection: no double-space full stop or autocorrect.
            lastEditTime = Date.now()
            syncTimer.restart()
            commit(" ", 0, 0)
            recent = " "
            lastSpaceTime = 0
            if (page !== "letters" && page !== "emoji")
                page = "letters"
            return
        }
        var now = Date.now()
        if (word === "" && /[^\s.!?]\s$/.test(recent) && now - lastSpaceTime < 700) {
            lastEditTime = now
            syncTimer.restart()
            commit(". ", -1, 1)          // replace the space just typed
            recent = (recent.slice(0, -1) + ". ").slice(-4)
            lastSpaceTime = 0
            lastCorrection = null
            prevWord = ""
        } else {
            endWord(" ")
            lastSpaceTime = now
        }
        if (page !== "letters" && page !== "emoji")
            page = "letters"
    }

    function pressShift() {
        var now = Date.now()
        if (shiftState === 1 && now - lastShiftTime < 350)
            shiftState = 2
        else
            shiftState = shiftState === 0 ? 1 : 0
        autoShifted = false
        lastShiftTime = now
    }

    function doBackspace() {
        if (emojiSearch) {
            searchText = searchText.slice(0, -1)
            return
        }
        lastEditTime = Date.now()
        syncTimer.restart()
        if (dropSelection()) {
            backspace()           // deletes the selection
            return
        }
        if (swiped && word === swiped.text) {
            // Right after a swipe, backspace takes the whole word away.
            var n = word.length
            commit("", -n, n)
            recent = recent.slice(0, Math.max(0, recent.length - n))
            swiped = null
            word = ""
            rejected = ""
            return
        }
        var c = lastCorrection
        if (c) {
            // Undo the autocorrection that was just made, and keep the typed word.
            var len = c.corrected.length + c.sep.length
            commit(c.original, -len, len)
            lastCorrection = null
            word = c.original
            rejected = c.original
            prevWord = c.prev
            brokenWord = false
            recent = (recent.slice(0, Math.max(0, recent.length - len)) + c.original).slice(-4)
            return
        }
        backspace()
        recent = recent.slice(0, -1)
        if (word !== "")
            word = word.slice(0, -1)
        rejected = ""
    }

    // --- key drawing ----------------------------------------------------------------
    Repeater {
        model: kb.page === "emoji" ? [] : kb.keys
        delegate: Rectangle {
            readonly property var k: modelData
            readonly property bool down: kb.pressedIndexes.indexOf(k.index) >= 0
            x: (k.x - (k.bare ? 0 : kb.grow)) * kb.sx
            y: k.y * kb.sy
            width: (k.w + (k.bare ? 0 : 2 * kb.grow)) * kb.sx
            height: k.h * kb.sy
            radius: 10 * kb.unit
            // The return key is coloured for the app's Go/Send; the Sailfish style also
            // tints it the rest of the time.
            readonly property bool lit: k.type === "return" && kb.actionHighlighted
            readonly property bool tinted: kb.silica && k.type === "return" && !lit
            // The compact mic key while dictating: filled with the highlight colour.
            readonly property bool live: k.type === "mic" && !k.bare && kb.voiceState !== ""
            // Function keys in the Sailfish style: no glass, dimmer edges and labels.
            readonly property bool fn: kb.silica && !k.bare && (k.type === "shift" || k.type === "backspace"
                                       || k.type === "mode" || k.type === "emoji" || k.type === "globe"
                                       || k.type === "mic")
            readonly property color ink: live ? kb.accentTextColor : lit ? kb.accentTextColor : tinted ? kb.accentColor
                                       : fn ? kb.secondaryTextColor : kb.textColor
            color: k.bare ? "transparent"
                 : k.plain ? (down ? kb.keyPressedColor : "transparent")   // number pad: no box until pressed
                 : lit || live ? kb.accentColor
                 : (down && (k.type !== "char" || k.pad)) ? kb.keyPressedColor
                 : tinted ? kb.returnTintColor
                 : fn ? "transparent"
                 : kb.keyColor

            Text {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: (k.pad && k.row < 3 ? -9 : k.type === "char" ? -1.6 : k.type === "mode" ? -0.8 : 0) * kb.unit
                anchors.horizontalCenterOffset: (k.type === "mode" ? 1 : k.type === "char" ? -1.5 : 0) * kb.unit
                // Inter is a little wider than the iOS system font; narrow letters to match.
                transform: Scale { origin.x: width / 2; xScale: k.type === "char" ? 0.92 : 1 }
                visible: !kb.trackpad
                text: k.type === "char" ? (k.label || kb.forApp(kb.labelFor(k)))
                    : k.type === "mode" ? k.label
                    : (k.type === "return" && kb.emojiSearch) ? "Done"
                    : (k.type === "return" && kb.actionLabel !== "") ? kb.actionLabel
                    : (k.type === "space" && (kb.multiLang || kb.silica)) ? G.get(kb.language).name
                    : ""
                color: parent.ink
                opacity: (k.type === "return" && !kb.actionEnabled && !kb.emojiSearch) ? 0.4
                       : k.type === "space" ? 0.6 : 1
                font.family: kb.fontFamily
                font.weight: kb.silica ? Font.Light : Font.Normal
                font.pixelSize: (k.type === "char" ? 30 : k.type === "space" ? 22 : 26) * kb.unit
            }

            // The letters under a digit on the number pad, as on a phone dial.
            Text {
                visible: !!k.sub && !kb.trackpad
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 9 * kb.unit
                text: k.sub || ""
                color: parent.ink
                opacity: 0.85
                font.family: kb.fontFamily
                font.weight: Font.DemiBold
                font.pixelSize: 13 * kb.unit
                font.letterSpacing: 2 * kb.unit
            }

            Icon {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: (k.type === "return" ? -0.6 : 0.8) * kb.unit
                visible: name !== "" && !kb.trackpad
                scaleFactor: kb.unit
                color: parent.ink
                cutout: kb.solidColor
                // The search is always lower case, so shift shows off there.
                name: k.type === "shift" ? (kb.emojiSearch ? "shift" : kb.shiftState === 2 ? "capsLock" : kb.shiftState === 1 ? "shiftOn" : "shift")
                    : k.type === "backspace" ? "backspace"
                    : (k.type === "return" && kb.actionLabel === "" && !kb.emojiSearch) ? "return"
                    : (k.type === "mic" && !k.bare) ? "mic"
                    : ""
            }

            // The emoji or globe key in the strip below the keys, and the mic on its right.
            Icon {
                visible: k.bare === true && !kb.trackpad
                x: ((k.icx || L.STRIP_ICON.cx) - k.x) * kb.sx - width / 2
                y: (L.STRIP_ICON.cy - k.y) * kb.sy - height / 2
                scaleFactor: kb.unit
                color: k.type === "mic" && kb.voiceState !== "" ? kb.accentColor : kb.textColor
                cutout: kb.solidColor
                name: k.type === "globe" ? "globe" : k.type === "emoji" ? "emoji" : k.type === "mic" ? "mic" : ""
            }
            // The emoji key next to 123 (two or more languages).
            Icon {
                visible: k.type === "emoji" && !k.bare && !kb.trackpad
                anchors.centerIn: parent
                scaleFactor: kb.unit * 0.7
                color: parent.fn && !parent.down ? kb.secondarySolidColor : parent.ink
                cutout: parent.down ? kb.keyPressedColor : kb.silica ? kb.solidColor : kb.keyColor
                name: "emoji"
            }
        }
    }

    // Sailfish style: Silica-like key edges, faint sides and top and bottom edges that
    // fade out before the rounded corners (like Silica's Separator). All keys are drawn
    // in this one canvas, repainted only when the keys or colours change.
    Canvas {
        id: keyEdges
        anchors.fill: parent
        visible: kb.silica && kb.page !== "emoji"
        readonly property var deps: [kb.keys, kb.width, kb.height, kb.grow, kb.actionHighlighted,
                                     kb.keyEdgeColor, kb.fnEdgeColor, kb.keySideColor,
                                     kb.returnEdgeColor, kb.accentColor, kb.edgeWidth, visible]
        onDepsChanged: requestPaint()
        // The first drawing: nothing above changes when the keyboard first appears.
        Component.onCompleted: requestPaint()
        onAvailableChanged: if (available) requestPaint()
        // Colours as rgba() text: gradient stops take strings, and a colour passed
        // as a value can lose its alpha on the way.
        function css(c) {
            return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + ","
                    + Math.round(c.b * 255) + "," + c.a + ")"
        }
        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            if (!visible)
                return
            var ew = kb.edgeWidth
            var r = 10 * kb.unit
            for (var i = 0; i < kb.keys.length; i++) {
                var k = kb.keys[i]
                if (k.bare || k.plain)
                    continue
                var ret = k.type === "return"
                if (ret && kb.actionHighlighted)
                    continue                      // the solid Go/Send key has no edges
                var fn = k.type === "shift" || k.type === "backspace" || k.type === "mode"
                      || k.type === "emoji" || k.type === "globe" || k.type === "mic"
                var edge = ret ? kb.returnEdgeColor : fn ? kb.fnEdgeColor : kb.keyEdgeColor
                var side = ret ? kb.alpha(kb.accentColor, 0.15) : kb.keySideColor
                var x = (k.x - kb.grow) * kb.sx, y = k.y * kb.sy
                var w = (k.w + 2 * kb.grow) * kb.sx, h = k.h * kb.sy
                ctx.fillStyle = css(side)
                ctx.fillRect(x, y + r, ew, h - 2 * r)
                ctx.fillRect(x + w - ew, y + r, ew, h - 2 * r)
                var g = ctx.createLinearGradient(x, 0, x + w, 0)
                g.addColorStop(0.12, css(kb.alpha(edge, 0)))
                g.addColorStop(0.5, css(edge))
                g.addColorStop(0.88, css(kb.alpha(edge, 0)))
                ctx.fillStyle = g
                ctx.fillRect(x, y, w, ew)
                ctx.fillRect(x, y + h - ew, w, ew)
            }
        }
    }

    // --- touch handling -------------------------------------------------------------
    property var touches: ({})    // pointId -> { key, startX, lastX, done, mode }

    function keyAt(px, py) {
        return L.hitTest(keys, px / sx, py / sy, compact)
    }

    function setPressed(list) { pressedIndexes = list }

    function refreshPressed() {
        var list = []
        for (var id in touches)
            if (touches[id].key && !touches[id].done && touches[id].mode !== "swipe")
                list.push(touches[id].key.index)
        setPressed(list)
    }

    function showPopupFor(k) {
        popupKey = (k && k.type === "char" && !k.pad) ? k : null   // no balloon on the number pad
    }

    function startTouch(id, px, py) {
        var k = keyAt(px, py)
        // Any other touch ends dictation, so typed and spoken text don't mix.
        if (!(k && k.type === "mic"))
            stopVoice()
        // Rollover typing: a new finger commits the letter under the previous finger.
        for (var other in touches) {
            var t = touches[other]
            if (!t.done && t.key && t.key.type === "char" && t.mode === "") {
                typeText(labelFor(t.key))
                t.done = true
            }
        }
        if (customRow && py < barHeight) {
            var ct = customTargetAt(px)
            touches[id] = { key: null, custom: ct, startX: px, lastX: px, done: false, mode: "" }
            customPressed = ct
            if (ct !== "")
                buzz()
            if (ct === "paste")
                pasteHold.restart()
            return
        }
        if (barVisible && py < barHeight) {
            var slot = Math.floor(px / (width / 3))
            var paste = pasteChip && slot === 0
            var slotIt = slotItem(slot)
            touches[id] = { key: null, bar: slot, paste: paste, offset: pasteChip ? 1 : 0,
                            edit: slotIt && slotIt.edit ? slotIt.edit : "",
                            startX: px, lastX: px, done: false, mode: "" }
            barPressed = slotItem(slot) ? slot : -1
            if (paste)
                pasteHold.restart()
            return
        }
        touches[id] = { key: k, startX: px, startY: py, lastX: px, done: false, mode: "",
                        path: (canSwipe && k && k.type === "char") ? [{ x: px / sx, y: py / sy }] : null }
        if (!k) {
            refreshPressed()
            return
        }
        if (!k.bare)
            buzz()
        if (k.type === "char")
            showPopupFor(k)
        if (k.type === "shift") {
            pressShift()
        } else if (k.type === "backspace") {
            doBackspace()
            repeatTimer.interval = 450
            repeatTimer.restart()
        }
        // Slide from 123, as on iOS: the numbers page shows at once; let go on a character
        // to type it and come back to the letters. Its hold menu (where it has one) waits 0.8 s.
        if (k.type === "mode" && k.row === 3 && !k.pad && page === "letters" && k.target === "numbers"
                && !emojiSearch) {
            var t0 = touches[id]
            t0.mode = "slide123"
            t0.origin = k
            page = k.target
            t0.key = keyAt(px, py)
            if (opensMenu(k)) {
                slideMenuTimer.pointId = id
                slideMenuTimer.restart()
            }
            refreshPressed()
            return
        }
        holdTimer.pointId = id
        holdTimer.restart()
        refreshPressed()
    }

    function moveTouch(id, px, py) {
        var t = touches[id]
        if (!t || t.done)
            return
        if (clipMenuOpen && (t.custom !== undefined || t.bar !== undefined)) {
            // The chip's list: the row under the finger, none off the list.
            var r = Math.floor((py - clipMenu.y - clipMenu.rowsTop) / clipMenu.rowH)
            clipMenuIndex = px >= clipMenu.x && px < clipMenu.x + clipMenu.width && r >= 0 && r < clipMenu.rows ? r : -1
            return
        }
        if ((t.paste || t.custom === "paste") && !clipMenuOpen
                && (t.swiped || Math.abs(px - t.startX) > chipSwipe * sx)) {
            // Sideways on the chip: paste once (on release).
            if (!t.swiped) {
                t.swiped = true
                pasteHold.stop()
                chipSwiped = true
            }
            return
        }
        if (t.custom !== undefined) {
            // Sliding off a custom-row key cancels it, as on a key.
            customPressed = py < barHeight && customTargetAt(px) === t.custom ? t.custom : ""
            return
        }
        if (t.bar !== undefined) {
            // Sliding off a slot cancels it, as on a key.
            var on = py < barHeight && Math.floor(px / (width / 3)) === t.bar
            barPressed = on && slotItem(t.bar) ? t.bar : -1
            return
        }
        if (t.mode === "accent") {
            var cellW = accentPopup.cellW
            var i = Math.floor((px - accentPopup.x) / cellW)
            accentIndex = Math.max(0, Math.min(accentKey.accents.length - 1, i))
            return
        }
        if (t.mode === "langmenu") {
            // The row under the finger; off the menu (any side), none: letting go then picks
            // nothing (on the emoji / 123 menu, the key's own action).
            if (px >= langMenu.x && px < langMenu.x + langMenu.width
                    && py >= langMenu.y && py < langMenu.y + langMenu.height)
                langMenuIndex = Math.max(0, Math.min(menuItems.length - 1,
                                                     Math.floor((py - langMenu.y - langMenu.pad) / langMenu.rowH)))
            else
                langMenuIndex = -1
            return
        }
        if (t.mode === "slide123") {
            var sk = keyAt(px, py)
            var sxd = (px - t.startX) / sx, syd = (py - t.startY) / sy
            if (slideMenuTimer.pointId === id && sxd * sxd + syd * syd > 0.25 * L.PITCH * L.PITCH)
                slideMenuTimer.stop()          // moving: a slide, not a hold
            if (sk !== t.key) {
                t.key = sk
                showPopupFor(sk)
                refreshPressed()
            }
            return
        }
        if (t.path) {
            t.path.push({ x: px / sx, y: py / sy })
            if (t.mode === "swipe") {
                trail.add(px, py)
                return
            }
            // Moving further than about one key from where the finger landed starts a swipe;
            // shorter slides still just move to the neighbouring letter.
            var dx = (px - t.startX) / sx, dy = (py - t.startY) / sy
            if (t.mode === "" && dx * dx + dy * dy > 1.21 * L.PITCH * L.PITCH && onlyTouch(id)) {
                startSwipe(id)
                return
            }
        }
        if (t.mode === "trackpad") {
            // Sideways a character every 13 units, up and down a line every 36, counted
            // apart so a diagonal slide moves both ways and a sideways wobble keeps the line.
            var step = 13 * sx, vstep = 36 * sy
            while (px - t.lastX > step) { cursorStep(1); t.lastX += step }
            while (t.lastX - px > step) { cursorStep(-1); t.lastX -= step }
            while (py - t.lastY > vstep) { cursorLine(1); t.lastY += vstep }
            while (t.lastY - py > vstep) { cursorLine(-1); t.lastY -= vstep }
            setEdge(px, py)
            return
        }
        var k = keyAt(px, py)
        if (t.key && t.key.type === "char" && k && k.type === "char" && k !== t.key) {
            t.key = k             // slide to a neighbouring letter, like iOS
            showPopupFor(k)
            holdTimer.restart()
            refreshPressed()
        } else if (t.key && t.key.type === "space" && t.mode === "") {
            // The trackpad starts only from a still hold on space, as on iOS: moving
            // more than half a key cancels the hold, and the trackpad moves from where
            // the finger is when the hold fires.
            t.lastX = px
            t.lastY = py
            var mx = (px - t.startX) / sx, my = (py - t.startY) / sy
            if (holdTimer.pointId === id && mx * mx + my * my > 0.25 * L.PITCH * L.PITCH)
                holdTimer.stop()
        }
    }

    function endTouch(id, px, py, cancelled) {
        var t = touches[id]
        delete touches[id]
        if (holdTimer.pointId === id)
            holdTimer.stop()
        if (slideMenuTimer.pointId === id)
            slideMenuTimer.stop()
        if (!t)
            return
        if (t.mode === "swipe") {
            swiping = false
            trail.clear()
            if (!cancelled)
                swipeWord(t.path)
            refreshPressed()
            return
        }
        if (clipMenuOpen && (t.custom !== undefined || t.bar !== undefined)) {
            customPressed = ""
            barPressed = -1
            pasteHold.stop()
            if (cancelled)
                clipMenuIndex = -1
            clipMenuPick()
            return
        }
        if (t.swiped) {
            // Let go off the bar (slid down onto the keys): nothing, as for a tap.
            customPressed = ""
            barPressed = -1
            chipSwiped = false
            if (!cancelled && py < barHeight)
                pasteOnce()
            return
        }
        if (t.custom !== undefined) {
            customPressed = ""
            pasteHold.stop()
            if (cancelled || t.custom === "" || py >= barHeight || customTargetAt(px) !== t.custom)
                return
            if (t.custom === "paste") {
                pasteClipboard()
            } else if (t.custom === "cut" || t.custom === "copy") {
                editAction(t.custom)
            } else {
                typeText(customChars[Number(t.custom.slice(1))])
            }
            return
        }
        if (t.bar !== undefined) {
            barPressed = -1
            pasteHold.stop()
            if (cancelled || py >= barHeight || Math.floor(px / (width / 3)) !== t.bar)
                return
            if (t.paste) {
                pasteClipboard()
            } else if (t.edit !== "") {
                editAction(t.edit)
            } else {
                pickSuggestion(t.bar - t.offset)
            }
            return
        }
        if (t.key && t.key.type === "backspace")
            repeatTimer.stop()
        if (t.mode === "accent") {
            if (!cancelled)
                typeText(accentKey.accents[accentIndex])
            accentKey = null
        } else if (t.mode === "langmenu") {
            var mk = langMenuKey
            var item = langMenuIndex >= 0 ? menuItems[langMenuIndex] : ""
            langMenuKey = null
            if (cancelled) {
            } else if (item === "settings") {
                openSettings()
            } else if (item !== "") {
                if (item !== language)
                    setLanguage(item)
            } else if (mk.type === "emoji") {
                // Held, but nothing chosen: the key's own action.
                if (emojiSearch)
                    endEmojiSearch("emoji")
                page = "emoji"
            } else if (mk.type === "mode") {
                page = mk.target
            }
        } else if (t.mode === "trackpad") {
            trackpad = false
            setEdge(-1, -1, true)
        } else if (t.mode === "slide123") {
            // Let go on a character: type it, back to the letters. On space: a space (which
            // goes back by itself). Anywhere else, 123 itself included: stay on the numbers.
            var rk = cancelled ? null : keyAt(px, py)
            showPopupFor(null)
            if (rk && rk.type === "char") {
                typeText(labelFor(rk))
                page = "letters"
            } else if (rk && rk.type === "space") {
                typeSpace()
            }
        } else if (!t.done && t.key && !cancelled) {
            var k = t.key
            if (k.type === "char") {
                typeText(labelFor(k))
                if (page !== "letters" && k.ch === "'")
                    page = "letters"
            } else if (k.type === "space") {
                // Compact: a clear sideways swipe on space (1.5 keys or more) switches language (right: next).
                var fx = (px - t.startX) / sx, fy = (py - t.startY) / sy
                if (compact && multiLang && !emojiSearch && Math.abs(fx) > 1.5 * L.PITCH && Math.abs(fx) > 2 * Math.abs(fy)) {
                    stepLanguage(fx > 0 ? 1 : -1)
                } else {
                    typeSpace()
                }
            } else if (k.type === "return" && emojiSearch) {
                endEmojiSearch("letters")
            } else if (k.type === "return") {
                if (word !== "")
                    endWord("")
                lastCorrection = null
                prevWord = ""
                if (actionEnabled)
                    actionKey()
                recent = ""
            } else if (k.type === "mode") {
                page = k.target
            } else if (k.type === "emoji") {
                if (emojiSearch)
                    endEmojiSearch("emoji")
                page = "emoji"
            } else if (k.type === "globe") {
                nextLanguage()
            } else if (k.type === "mic") {
                toggleVoice()
            }
        }
        if (popupKey && t.key === popupKey)
            showPopupFor(null)
        refreshPressed()
    }

    function onlyTouch(id) {
        for (var other in touches)
            if (other != id && !touches[other].done)
                return false
        return true
    }

    function startSwipe(id) {
        var t = touches[id]
        t.mode = "swipe"
        swiping = true
        holdTimer.stop()
        showPopupFor(null)
        trail.clear()
        for (var i = 0; i < t.path.length; ++i)
            trail.add(t.path[i].x * sx, t.path[i].y * sy)
        refreshPressed()
    }

    function endAllTouches() {
        swiping = false
        trail.clear()
        touches = ({})
        holdTimer.stop()
        slideMenuTimer.stop()
        repeatTimer.stop()
        pasteHold.stop()
        clipMenuOpen = false
        clipMenuIndex = -1
        chipSwiped = false
        customPressed = ""
        popupKey = null
        accentKey = null
        langMenuKey = null
        barPressed = -1
        setPressed([])
    }

    // A finger has rested on its key: accents, the trackpad, or the language list.
    function holdKey(id) {
        var t = touches[id]
        if (t && t.mode === "slide123") {
            // 123 held still for 0.8 s: its Keyboard Settings… menu, over the numbers page.
            if (!t.done && opensMenu(t.origin)) {
                t.mode = "langmenu"
                langMenuKey = t.origin
                langMenuIndex = -1
                showPopupFor(null)
                refreshPressed()
            }
            return
        }
        if (!t || t.done || !t.key || t.mode !== "")
            return            // already an accent list, trackpad, menu or swipe
        if (t.key.type === "char" && t.key.accents !== "") {
            t.mode = "accent"
            accentIndex = 0
            accentKey = t.key
            showPopupFor(null)
        } else if (t.key.type === "space") {
            enterTrackpad(id)
        } else if (opensMenu(t.key)) {
            t.mode = "langmenu"
            langMenuKey = t.key
            // Nothing picked: the finger is still on the key, outside the menu. The language in
            // use is shown in the ambience colour (Classic: blue).
            langMenuIndex = -1
            refreshPressed()
        }
    }

    function enterTrackpad(id) {
        var t = touches[id]
        if (!t || t.done || emojiSearch)
            return
        t.mode = "trackpad"
        trackpad = true
        if (t.lastY === undefined)
            t.lastY = t.startY
        setEdge(-1, -1, true)
        refreshPressed()
    }

    // Trackpad edges: the space bar is near the bottom, so there is little room to slide.
    // A finger resting in the outer 15 units (or above the keyboard) keeps the cursor
    // moving that way: after 300 ms, a character every 60 ms or a line every 150 ms.
    property int edgeX: 0
    property int edgeY: 0
    property double edgeSince: 0
    property double edgeLastX: 0
    property double edgeLastY: 0
    function setEdge(px, py, off) {
        var e = 15
        var dx = off ? 0 : px < e * sx ? -1 : px > width - e * sx ? 1 : 0
        var dy = off ? 0 : py < 0 ? -1 : py > height - e * sy ? 1 : 0
        if (dx === edgeX && dy === edgeY)
            return
        edgeX = dx
        edgeY = dy
        edgeSince = edgeLastX = edgeLastY = Date.now()
    }
    function edgeTick() {
        var now = Date.now()
        if (now - edgeSince < 300)
            return
        if (edgeX !== 0 && now - Math.max(edgeLastX, edgeSince + 240) >= 60) {
            cursorStep(edgeX)
            edgeLastX = now
        }
        if (edgeY !== 0 && now - Math.max(edgeLastY, edgeSince + 150) >= 150) {
            cursorLine(edgeY)
            edgeLastY = now
        }
    }
    Timer {
        id: edgeTimer
        interval: 30
        repeat: true
        running: kb.trackpad && (kb.edgeX !== 0 || kb.edgeY !== 0)
        onTriggered: kb.edgeTick()
    }

    Timer {
        id: copiedTimer
        interval: 1200
        onTriggered: kb.copiedFlash = false
    }

    Timer {
        id: voiceNoteTimer
        interval: 3000
        onTriggered: if (kb.voiceState === "") kb.voiceNote = ""
    }

    Timer {
        id: clipEmpty
        interval: 1000
        onTriggered: kb.clipEmptied()
    }

    Timer {
        id: pasteHold
        interval: 500
        onTriggered: kb.chipHeld()
    }

    Timer {
        id: holdTimer
        property var pointId: -1
        interval: 420
        onTriggered: kb.holdKey(pointId)
    }

    // 123's hold menu waits longer than the other holds, so a hesitant slide from 123 still types.
    Timer {
        id: slideMenuTimer
        property var pointId: -1
        interval: 800
        onTriggered: kb.holdKey(pointId)
    }

    Timer {
        id: repeatTimer
        repeat: true
        onTriggered: {
            kb.doBackspace()
            interval = 90
        }
    }

    Timer {
        id: barTimer
        interval: 1
        onTriggered: kb.updateBar()
    }

    Timer {
        id: syncTimer
        interval: 450
        onTriggered: kb.contextWanted()
    }

    // Learned words are kept in dconf (Nemo.Configuration). Without it (desktop
    // preview), learning still works but is forgotten on restart.
    // Ambience colours from Silica's Theme (missing on the desktop preview).
    Loader {
        id: sailfish
        source: "Ambience.qml"
    }
    readonly property string themeStatus: sailfish.status === Loader.Ready ? "loaded"
                                        : sailfish.status === Loader.Error ? "failed" : "loading"

    // Key vibration (missing on the desktop preview).
    Loader {
        id: feedback
        source: "Feedback.qml"
        active: kb.keyVibration && kb.previewAmbience === null
    }
    // One short pulse as a key goes down: not for the strip's icons or the suggestion
    // bar, not while a swipe moves on, not for backspace repeats. On the emoji page:
    // emoji, ABC and backspace.
    function buzz() {
        if (feedback.item)
            feedback.item.play()
    }

    // The system clipboard (missing on the desktop preview).
    Loader {
        id: clipboard
        source: "ClipboardSource.qml"
    }

    Loader {
        id: store
        source: "Store.qml"
        onLoaded: {
            kb.checkForget()
            kb.migrateLearned()
            kb.flush(true)          // Settings shows the count of moved words before the keyboard first hides
            var want = String(item.language)
            kb.setLanguage(kb.languages.indexOf(want) >= 0 ? want : kb.languages[0], true)
            barTimer.restart()
        }
    }

    Connections {
        target: store.item
        onForgetChanged: kb.checkForget()
    }

    Timer {
        id: saveTimer
        interval: 4000
        onTriggered: kb.flush()
    }

    // Load the dictionary shortly after start, not on the first key press.
    Timer {
        running: true
        interval: 300
        onTriggered: { P.init(); kb.updateBar(); if (kb.swipeEnabled) S.buildIndex() }
    }

    // --- custom keys row (in place of the suggestion bar) -----------------------------
    Item {
        id: customRowView
        visible: kb.customRow && !kb.trackpad
        width: kb.width
        height: kb.barHeight
        readonly property real slotW: width / 10
        readonly property real keyH: 48 * kb.sy

        Repeater {
            model: kb.customChars
            delegate: Rectangle {
                readonly property bool down: kb.customPressed === "c" + index
                x: index * customRowView.slotW + 3 * kb.unit
                width: customRowView.slotW - 6 * kb.unit
                height: customRowView.keyH
                anchors.verticalCenter: parent.verticalCenter
                radius: 8 * kb.unit
                color: down ? kb.keyPressedColor : kb.keyColor
                KeyEdges {
                    visible: kb.silica
                    edge: kb.keyEdgeColor
                    side: kb.keySideColor
                    ew: kb.edgeWidth
                    r: 8 * kb.unit
                }
                Text {
                    anchors.centerIn: parent
                    text: modelData
                    color: kb.textColor
                    font.family: kb.fontFamily
                    font.weight: kb.silica ? Font.Light : Font.Normal
                    font.pixelSize: 26 * kb.unit
                }
            }
        }

        // Cut and Copy while text is selected (none out of a password field).
        Repeater {
            model: kb.customRow && kb.hasSelection && !kb.hiddenText ? ["cut", "copy"] : []
            delegate: Rectangle {
                readonly property bool down: kb.customPressed === modelData
                readonly property bool ticked: modelData === "copy" && kb.copiedFlash
                x: (6 + index * 2) * customRowView.slotW + 3 * kb.unit
                width: 2 * customRowView.slotW - 6 * kb.unit
                height: customRowView.keyH
                anchors.verticalCenter: parent.verticalCenter
                radius: 8 * kb.unit
                color: down ? kb.keyPressedColor : kb.keyColor
                KeyEdges {
                    visible: kb.silica
                    edge: kb.fnEdgeColor
                    side: kb.keySideColor
                    ew: kb.edgeWidth
                    r: 8 * kb.unit
                }
                Icon {
                    anchors.centerIn: parent
                    visible: !parent.ticked
                    name: modelData
                    scaleFactor: 0.9 * kb.unit
                    color: kb.textColor
                }
                Text {
                    anchors.centerIn: parent
                    visible: parent.ticked
                    text: "\u2713"
                    color: kb.textColor
                    font.family: kb.fontFamily
                    font.pixelSize: 26 * kb.unit
                }
            }
        }

        // The paste chip, on the right: tap to paste, swipe to paste and delete, hold for the menu.
        Rectangle {
            id: customChip
            // Swiped: orange.
            readonly property bool armed: kb.chipSwiped && kb.customPressed === "paste"
            readonly property color ink: armed ? kb.clearColor : kb.textColor
            visible: kb.chipText !== "" && !kb.hasSelection
            x: 6 * customRowView.slotW + 3 * kb.unit
            width: 4 * customRowView.slotW - 6 * kb.unit
            height: customRowView.keyH
            anchors.verticalCenter: parent.verticalCenter
            radius: 9 * kb.unit
            color: armed ? kb.mix(kb.solidColor, kb.clearColor, 0.22)
                 : kb.customPressed === "paste" ? kb.keyPressedColor : kb.keyColor

            Icon {
                id: customClipIcon
                name: "clipboard"
                scaleFactor: 0.85 * kb.unit
                color: customChip.ink
                x: 12 * kb.unit
                anchors.verticalCenter: parent.verticalCenter
            }
            Column {
                anchors.left: customClipIcon.right
                anchors.leftMargin: 8 * kb.unit
                anchors.right: parent.right
                anchors.rightMargin: 10 * kb.unit
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    objectName: "customChipTitle"
                    text: kb.chipSwiped ? "Paste & delete" : "Paste"
                    color: customChip.ink
                    font.family: kb.fontFamily
                    font.pixelSize: 19 * kb.unit
                }
                Text {
                    objectName: "customChipPreview"
                    width: parent.width
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    visible: text !== ""
                    text: kb.clipPreview
                    color: kb.alpha(kb.textColor, 0.72)
                    font.family: kb.fontFamily
                    font.pixelSize: 13 * kb.unit
                }
            }
        }
    }

    // --- suggestion bar -------------------------------------------------------------
    Item {
        id: barView
        visible: kb.barVisible && !kb.trackpad
        width: kb.width
        height: kb.barHeight
        readonly property real slotW: width / 3

        // While dictating: Starting… / Listening… (in the highlight colour); after an error, why.
        Text {
            objectName: "voiceNote"
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 1 * kb.sy
            width: parent.width - 24 * kb.unit
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            visible: kb.voiceNote !== ""
            text: kb.voiceNote
            color: kb.voiceState === "listening" ? kb.accentColor : kb.secondaryTextColor
            font.family: kb.fontFamily
            font.pixelSize: 24 * kb.unit
        }
        Repeater {
            model: 3
            delegate: Item {
                readonly property var item: kb.slotItem(index)
                readonly property bool chip: item !== null && item.paste === true
                readonly property bool lit: item !== null && !chip && (kb.barPressed === index || item.auto)
                x: index * barView.slotW
                width: barView.slotW
                height: barView.height

                Rectangle {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 1 * kb.sy
                    width: parent.width - 10 * kb.unit
                    height: 48 * kb.sy
                    radius: 9 * kb.unit
                    // The Sailfish style marks the chosen word by its colour alone.
                    visible: parent.lit && (!kb.silica || kb.barPressed === index)
                    color: kb.barPressed === index ? kb.keyPressedColor : kb.barHighlightColor
                }
                Text {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 1 * kb.sy
                    width: parent.width - 24 * kb.unit
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideMiddle
                    visible: !parent.chip
                    text: parent.item && !parent.chip ? kb.forApp(parent.item.quoted ? "\u201C" + parent.item.text + "\u201D" : parent.item.text) : ""
                    color: parent.lit && kb.barPressed !== index && kb.silica ? kb.barHighlightTextColor
                         : kb.silica && parent.item && parent.item.quoted ? kb.secondaryTextColor
                         : kb.textColor
                    font.family: kb.fontFamily
                    font.weight: kb.silica && parent.lit ? Font.DemiBold : Font.Normal
                    font.pixelSize: 24 * kb.unit
                }

                // Paste chip: "Paste" over a one-line preview; swiped, "Paste & delete" in orange.
                Rectangle {
                    id: chipBox
                    readonly property bool armed: kb.chipSwiped && kb.barPressed === index
                    readonly property color ink: armed ? kb.clearColor : kb.textColor
                    visible: parent.chip
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 1 * kb.sy
                    width: parent.width - 10 * kb.unit
                    height: 48 * kb.sy
                    radius: 9 * kb.unit
                    color: armed ? kb.mix(kb.solidColor, kb.clearColor, 0.22)
                         : kb.barPressed === index ? kb.keyPressedColor : kb.keyColor

                    Icon {
                        id: clipIcon
                        name: "clipboard"
                        scaleFactor: 0.85 * kb.unit
                        color: chipBox.ink
                        x: 12 * kb.unit
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Column {
                        anchors.left: clipIcon.right
                        anchors.leftMargin: 8 * kb.unit
                        anchors.right: parent.right
                        anchors.rightMargin: 10 * kb.unit
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            objectName: "chipTitle"
                            text: kb.chipSwiped ? "Paste & delete" : "Paste"
                            color: chipBox.ink
                            font.family: kb.fontFamily
                            font.pixelSize: 19 * kb.unit
                        }
                        Text {
                            objectName: "chipPreview"
                            width: parent.width
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            visible: text !== ""
                            text: kb.clipPreview
                            color: kb.alpha(kb.textColor, 0.72)
                            font.family: kb.fontFamily
                            font.pixelSize: 13 * kb.unit
                        }
                    }
                }
            }
        }

        Repeater {
            model: 2
            delegate: Rectangle {
                readonly property var leftItem: kb.slotItem(index)
                readonly property var rightItem: kb.slotItem(index + 1)
                x: (index + 1) * barView.slotW - width / 2
                y: 19 * kb.sy
                width: Math.max(1, 1.5 * kb.unit)
                height: 30 * kb.sy
                color: kb.separatorColor
                visible: leftItem !== null && rightItem !== null && !leftItem.auto && !rightItem.auto
                         && kb.barPressed !== index && kb.barPressed !== index + 1
            }
        }
    }

    // The line a swipe draws. Only the last stretch is kept, so it trails the finger.
    Canvas {
        id: trail
        anchors.fill: parent
        visible: kb.swiping
        property var pts: []
        function add(x, y) {
            pts.push({ x: x, y: y })
            if (pts.length > 40)
                pts.shift()
            requestPaint()
        }
        function clear() {
            pts = []
            requestPaint()
        }
        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            if (pts.length < 2)
                return
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            ctx.lineWidth = 9 * kb.unit
            ctx.strokeStyle = kb.alpha(kb.accentColor, 0.6)
            ctx.beginPath()
            ctx.moveTo(pts[0].x, pts[0].y)
            for (var i = 1; i < pts.length; ++i)
                ctx.lineTo(pts[i].x, pts[i].y)
            ctx.stroke()
        }
    }

    MultiPointTouchArea {
        anchors.fill: parent
        enabled: kb.page !== "emoji"
        mouseEnabled: true
        maximumTouchPoints: 5
        onPressed: {
            for (var i = 0; i < touchPoints.length; ++i)
                kb.startTouch(touchPoints[i].pointId, touchPoints[i].x, touchPoints[i].y)
        }
        onUpdated: {
            for (var i = 0; i < touchPoints.length; ++i)
                kb.moveTouch(touchPoints[i].pointId, touchPoints[i].x, touchPoints[i].y)
        }
        onReleased: {
            for (var i = 0; i < touchPoints.length; ++i)
                kb.endTouch(touchPoints[i].pointId, touchPoints[i].x, touchPoints[i].y, false)
        }
        onCanceled: kb.endAllTouches()
    }

    // --- emoji search row (in place of the suggestion bar) ---------------------------
    Item {
        id: searchRow
        visible: kb.emojiSearch && kb.page !== "emoji"
        width: kb.width
        height: kb.barHeight

        MouseArea { anchors.fill: parent }     // the row's touches never reach the keys

        Rectangle {
            id: searchField
            x: 9 * kb.sx
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 1 * kb.sy
            width: 200 * kb.sx
            height: 44 * kb.sy
            radius: height / 2
            color: kb.keyColor

            Icon {
                id: searchIcon
                x: 12 * kb.unit
                anchors.verticalCenter: parent.verticalCenter
                name: "search"
                scaleFactor: kb.unit
                color: kb.textColor
                opacity: 0.6
            }
            Text {
                id: searchLabel
                anchors.left: searchIcon.right
                anchors.leftMargin: 6 * kb.unit
                anchors.right: parent.right
                anchors.rightMargin: 14 * kb.unit
                anchors.verticalCenter: parent.verticalCenter
                // A no-break space at the end, so the cursor moves past a typed space.
                text: kb.searchText !== "" ? kb.searchText.replace(/ $/, "\u00a0") : "Search Emoji"
                color: kb.textColor
                opacity: kb.searchText !== "" ? 1 : 0.55
                elide: Text.ElideLeft
                font.family: kb.fontFamily
                font.pixelSize: 21 * kb.unit
            }
            Rectangle {
                // text cursor
                x: searchLabel.x + (kb.searchText !== "" ? Math.min(searchLabel.contentWidth, searchLabel.width) : 0) + 1 * kb.unit
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(1, 2 * kb.unit)
                height: 24 * kb.sy
                color: kb.accentColor
                SequentialAnimation on opacity {
                    running: searchRow.visible
                    loops: Animation.Infinite
                    NumberAnimation { to: 0; duration: 500; easing.type: Easing.InQuad }
                    NumberAnimation { to: 1; duration: 500; easing.type: Easing.OutQuad }
                }
            }
        }

        ListView {
            id: searchList
            anchors.left: searchField.right
            anchors.leftMargin: 6 * kb.sx
            anchors.right: parent.right
            height: parent.height
            orientation: ListView.Horizontal
            clip: true
            model: kb.searchResults
            delegate: Item {
                width: 58 * kb.unit
                height: searchList.height
                Image {
                    id: found
                    anchors.centerIn: parent
                    width: 40 * kb.unit
                    height: width
                    sourceSize.width: 72
                    sourceSize.height: 72
                    asynchronous: true
                    smooth: true
                    source: L.emojiFile(modelData)
                }
                Text {
                    visible: found.status === Image.Error
                    anchors.centerIn: parent
                    text: modelData
                    font.pixelSize: 36 * kb.unit
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: { kb.buzz(); kb.noteEmoji(modelData); kb.typeText(modelData, true) }
                }
            }
            onModelChanged: positionViewAtBeginning()
        }

        Text {
            anchors.left: searchList.left
            anchors.leftMargin: 10 * kb.unit
            anchors.verticalCenter: parent.verticalCenter
            visible: kb.searchText.replace(/ /g, "") !== "" && kb.searchResults.length === 0
            text: "No emoji found"
            color: kb.textColor
            opacity: 0.55
            font.family: kb.fontFamily
            font.pixelSize: 20 * kb.unit
        }
    }

    // --- popups ---------------------------------------------------------------------
    KeyPopup {
        id: keyPopup
        anchors.fill: parent
        visible: kb.popupKey !== null
        kx: kb.popupKey ? (kb.popupKey.x - kb.grow) * kb.sx : 0
        ky: kb.popupKey ? kb.popupKey.y * kb.sy : 0
        kw: kb.popupKey ? (kb.popupKey.w + 2 * kb.grow) * kb.sx : 0
        kh: kb.popupKey ? kb.popupKey.h * kb.sy : 0
        text: kb.popupKey ? kb.forApp(kb.labelFor(kb.popupKey)) : ""
        color: kb.popupColor
        textColor: kb.silica ? kb.ambienceColor : kb.textColor
        edgeColor: kb.silica ? kb.popupBorderColor : "transparent"
        fontFamily: kb.fontFamily
        unit: kb.unit
    }

    Rectangle {
        id: accentPopup
        readonly property real cellW: L.KEY_W * kb.sx
        readonly property int count: kb.accentKey ? kb.accentKey.accents.length : 0
        visible: kb.accentKey !== null
        width: count * cellW + 2 * 6 * kb.unit
        height: L.KEY_H * kb.sy * 1.05
        radius: 10 * kb.unit
        color: kb.popupColor
        border.color: kb.popupBorderColor
        border.width: kb.silica ? kb.edgeWidth : 1
        x: kb.accentKey ? Math.max(4 * kb.unit, Math.min(kb.width - width - 4 * kb.unit,
                                                         kb.accentKey.x * kb.sx - 6 * kb.unit)) : 0
        // Not above the keyboard's top edge, where it would be cut off (the top row).
        y: kb.accentKey ? Math.max(2 * kb.unit, kb.accentKey.y * kb.sy - height - 8 * kb.sy) : 0

        Row {
            x: 6 * kb.unit
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: kb.accentKey ? kb.accentKey.accents.split("") : []
                delegate: Rectangle {
                    width: accentPopup.cellW
                    height: accentPopup.height - 12 * kb.unit
                    radius: 8 * kb.unit
                    color: index === kb.accentIndex ? kb.menuPickColor : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: kb.shiftState > 0 ? modelData.toUpperCase() : modelData
                        color: index === kb.accentIndex ? kb.menuPickTextColor : kb.textColor
                        font.family: kb.fontFamily
                        font.weight: !kb.silica ? Font.Normal : index === kb.accentIndex ? Font.DemiBold : Font.Light
                        font.pixelSize: 32 * kb.unit
                    }
                }
            }
        }
    }

    // The hold menu (globe, or emoji / 123 where there is no globe): slide up to an item
    // and let go. It sits above the key that opened it. Classic: the iOS box. Sailfish style:
    // a full-width panel like Silica's menus, centred rows, a glow highlight and a separator.
    Rectangle {
        id: langMenu
        readonly property real keyTop: kb.langMenuKey ? Math.min(kb.langMenuKey.y, L.BAND[4][0]) : L.BAND[4][0]
        readonly property real pad: kb.silica ? 0 : 6 * kb.unit
        readonly property real rowH: Math.min(kb.silica ? 56 : 50, (keyTop - 12) / Math.max(1, kb.menuItems.length)) * kb.sy
        visible: kb.langMenuKey !== null
        x: kb.silica ? 0 : (kb.langMenuKey ? Math.min(Math.max(9, kb.langMenuKey.x), L.REF_W - 9 - 260) : 9) * kb.sx
        width: kb.silica ? kb.width : 260 * kb.sx
        height: kb.menuItems.length * rowH + 2 * pad
        y: keyTop * kb.sy - height
        radius: kb.silica ? 0 : 10 * kb.unit
        color: kb.silica ? kb.alpha(kb.themeDimmer, 1) : kb.popupColor
        border.color: kb.popupBorderColor
        border.width: kb.silica ? 0 : 1

        Repeater {
            model: kb.menuItems
            delegate: Rectangle {
                readonly property bool picked: index === kb.langMenuIndex
                x: langMenu.pad
                y: langMenu.pad + index * langMenu.rowH
                width: langMenu.width - 2 * langMenu.pad
                height: langMenu.rowH
                radius: kb.silica ? 0 : 8 * kb.unit
                color: picked && !kb.silica ? kb.menuPickColor : "transparent"
                // Sailfish style: a glow across the picked row, as in the clipboard menu.
                Rectangle {
                    visible: kb.silica && parent.picked
                    width: parent.height
                    height: parent.width
                    x: (parent.width - width) / 2
                    y: (parent.height - height) / 2
                    rotation: 90
                    gradient: Gradient {
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 0.3; color: kb.alpha(kb.ambienceColor, 0.3) }
                        GradientStop { position: 0.7; color: kb.alpha(kb.ambienceColor, 0.3) }
                        GradientStop { position: 1; color: "transparent" }
                    }
                }
                Text {
                    x: kb.silica ? (parent.width - width) / 2 : 14 * kb.unit
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData === "settings" ? "Keyboard Settings…" : G.get(modelData).name
                    color: picked ? kb.menuPickTextColor
                         : modelData === kb.language ? (kb.silica ? kb.ambienceColor : kb.menuPickColor) : kb.textColor
                    font.family: kb.fontFamily
                    font.weight: !kb.silica ? Font.Normal : picked ? Font.DemiBold : Font.Light
                    font.pixelSize: 24 * kb.unit
                }
                // Silica's Separator: a thin line under Keyboard Settings…, fading at both ends.
                // (Qt 5.6 has no horizontal gradients: a vertical one, turned on its side.)
                Rectangle {
                    visible: kb.silica && modelData === "settings" && kb.menuItems.length > 1
                    width: Math.max(1, Math.round(kb.unit))
                    height: parent.width - 40 * kb.sx
                    x: (parent.width - width) / 2
                    y: parent.height - height / 2 - width / 2
                    rotation: 90
                    gradient: Gradient {
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 0.5; color: kb.alpha(kb.ambienceColor, 0.6) }
                        GradientStop { position: 1; color: "transparent" }
                    }
                }
            }
        }
    }

    // The Paste chip's hold menu: the recent copies (newest first) and Clear clipboard, or
    // one row, Delete latest copy. It hangs below the bar: slide down to a row and let go.
    // Classic: the iOS box, as the language menu. Sailfish style: like Silica's menus, a solid
    // full-width panel with a small "Clipboard" header, centred rows fading out when too
    // long, faint separators, and a soft glow across the row under the finger.
    Rectangle {
        id: clipMenu
        readonly property int rows: kb.clipMenuFull ? kb.clipHistory.length + 1 : 1
        readonly property real pad: kb.silica ? 0 : 6 * kb.unit
        readonly property real head: kb.silica ? 26 * kb.sy : 0
        readonly property real rowsTop: pad + head  // where the first row starts
        readonly property real rowH: Math.min(kb.silica ? 56 : 50,
                                              (kb.height / kb.sy - L.BAND[0][0] - 16 - head / kb.sy) / Math.max(1, rows)) * kb.sy
        visible: kb.clipMenuOpen
        x: kb.silica ? 0 : kb.customRow ? kb.width - width - 9 * kb.sx : 9 * kb.sx
        y: kb.barHeight
        z: 20
        width: kb.silica ? kb.width : 340 * kb.sx
        height: head + rows * rowH + 2 * pad
        radius: kb.silica ? 0 : 10 * kb.unit
        color: kb.silica ? kb.alpha(kb.themeDimmer, 1) : kb.popupColor
        border.color: kb.popupBorderColor
        border.width: kb.silica ? 0 : 1

        Text {
            visible: kb.silica
            anchors.right: parent.right
            anchors.rightMargin: 16 * kb.unit
            y: (clipMenu.head - height) / 2 + 2 * kb.sy
            text: "Clipboard"
            color: kb.ambienceColor
            font.family: kb.fontFamily
            font.pixelSize: 15 * kb.unit
        }

        Repeater {
            model: clipMenu.rows
            delegate: Item {
                id: clipRow
                readonly property bool picked: index === kb.clipMenuIndex
                readonly property bool clear: index === clipMenu.rows - 1
                x: clipMenu.pad
                y: clipMenu.rowsTop + index * clipMenu.rowH
                width: clipMenu.width - 2 * clipMenu.pad
                height: clipMenu.rowH

                // Classic: the picked row's box.
                Rectangle {
                    visible: !kb.silica && clipRow.picked
                    anchors.fill: parent
                    radius: 8 * kb.unit
                    color: kb.menuPickColor
                }
                // Sailfish style: a glow across the picked row, fading at both ends.
                // (Qt 5.6 has no horizontal gradients: a vertical one, turned on its side.)
                Rectangle {
                    visible: kb.silica && clipRow.picked
                    width: parent.height
                    height: parent.width
                    x: (parent.width - width) / 2
                    y: (parent.height - height) / 2
                    rotation: 90
                    gradient: Gradient {
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 0.3; color: kb.alpha(kb.ambienceColor, 0.3) }
                        GradientStop { position: 0.7; color: kb.alpha(kb.ambienceColor, 0.3) }
                        GradientStop { position: 1; color: "transparent" }
                    }
                }
                Text {
                    id: clipLabel
                    readonly property bool tooLong: implicitWidth > width
                    x: 14 * kb.unit
                    width: parent.width - 28 * kb.unit
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: kb.silica && !tooLong ? Text.AlignHCenter : Text.AlignLeft
                    elide: kb.silica ? Text.ElideNone : Text.ElideRight
                    clip: kb.silica
                    text: !kb.clipMenuFull ? "Delete latest copy" : clipRow.clear ? "Clear clipboard"
                                                                             : kb.clipPreviewOf(String(kb.clipHistory[index]))
                    color: clipRow.clear || (kb.silica && clipRow.picked) ? kb.clearColor
                         : clipRow.picked ? kb.menuPickTextColor : kb.textColor
                    font.family: kb.fontFamily
                    font.weight: !kb.silica ? Font.Normal : clipRow.picked ? Font.Normal : Font.Light
                    font.pixelSize: 22 * kb.unit
                }
                // Sailfish style: a line too long fades out, as Silica's labels do.
                Rectangle {
                    visible: kb.silica && clipLabel.tooLong
                    readonly property real len: 40 * kb.unit
                    width: clipLabel.height
                    height: len
                    x: clipLabel.x + clipLabel.width - len / 2 - width / 2
                    y: clipLabel.y + (clipLabel.height - len) / 2
                    rotation: -90
                    gradient: Gradient {
                        GradientStop { position: 0; color: kb.alpha(kb.themeDimmer, 1) }
                        GradientStop { position: 1; color: kb.alpha(kb.themeDimmer, 0) }
                    }
                }
                // Sailfish style: a faint separator under each row but the last.
                Rectangle {
                    visible: kb.silica && index < clipMenu.rows - 1
                    width: Math.max(1, Math.round(kb.unit))
                    height: parent.width - 60 * kb.sx
                    x: (parent.width - width) / 2
                    y: parent.height - height / 2 - width / 2
                    rotation: 90
                    gradient: Gradient {
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 0.5; color: kb.alpha(kb.ambienceColor, 0.35) }
                        GradientStop { position: 1; color: "transparent" }
                    }
                }
            }
        }
    }

    // --- emoji page -----------------------------------------------------------------
    Item {
        id: emojiPage
        anchors.fill: parent
        visible: kb.page === "emoji"
        readonly property var emojiData: L.emojiPage(kb.recentEmoji, kb.compact ? 4 : 5)
        readonly property real lift: kb.compact ? L.REF_H - L.COMPACT_H : 0   // compact: shorter page

        Rectangle {
            id: searchPill
            x: 12 * kb.sx
            y: 14 * kb.sy
            width: parent.width - 24 * kb.sx
            height: 44 * kb.sy
            radius: height / 2
            color: kb.keyColor
            Icon {
                id: pillIcon
                x: 14 * kb.unit
                anchors.verticalCenter: parent.verticalCenter
                name: "search"
                scaleFactor: kb.unit
                color: kb.textColor
                opacity: 0.6
            }
            Text {
                anchors.left: pillIcon.right
                anchors.leftMargin: 8 * kb.unit
                anchors.verticalCenter: parent.verticalCenter
                text: "Search Emoji"
                color: kb.textColor
                opacity: 0.55
                font.family: kb.fontFamily
                font.pixelSize: 21 * kb.unit
            }
            MouseArea {
                anchors.fill: parent
                onClicked: kb.startEmojiSearch()
            }
        }

        GridView {
            id: emojiGrid
            x: 6 * kb.sx
            y: 70 * kb.sy
            width: parent.width - 12 * kb.sx
            height: (316 - emojiPage.lift) * kb.sy
            flow: GridView.FlowTopToBottom
            cellHeight: height / (kb.compact ? 4 : 5)
            cellWidth: cellHeight * 1.0
            clip: true
            model: kb.page === "emoji" ? emojiPage.emojiData.all : []
            delegate: Item {
                width: emojiGrid.cellWidth
                height: emojiGrid.cellHeight
                // A blank finishes the most-used column. It is not an emoji.
                readonly property bool gap: modelData === ""
                Image {
                    id: pic
                    anchors.centerIn: parent
                    width: 44 * kb.unit
                    height: width
                    sourceSize.width: 72
                    sourceSize.height: 72
                    asynchronous: true
                    smooth: true
                    visible: !gap
                    source: gap ? "" : L.emojiFile(modelData)
                }
                Text {
                    // Only when there is no picture for it.
                    visible: !gap && pic.status === Image.Error
                    anchors.centerIn: parent
                    text: modelData
                    font.pixelSize: 40 * kb.unit
                }
                // On click, not press, so scrolling the grid doesn't vibrate.
                MouseArea {
                    anchors.fill: parent
                    enabled: !gap
                    onClicked: { kb.buzz(); kb.noteEmoji(modelData); kb.typeText(modelData) }
                }
            }
        }

        Text {
            id: abcKey
            x: 20 * kb.sx
            y: (412 - emojiPage.lift) * kb.sy
            height: 50 * kb.sy
            verticalAlignment: Text.AlignVCenter
            text: "ABC"
            color: kb.textColor
            font.family: kb.fontFamily
            font.pixelSize: 22 * kb.unit
            MouseArea {
                anchors.fill: parent
                anchors.margins: -12 * kb.unit
                onClicked: { kb.buzz(); kb.page = "letters" }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: (416 - emojiPage.lift) * kb.sy
            spacing: 14 * kb.sx
            Repeater {
                model: emojiPage.emojiData.recent ? L.EMOJI.length + 1 : L.EMOJI.length
                delegate: Item {
                    width: 28 * kb.unit
                    height: width
                    readonly property bool clock: emojiPage.emojiData.recent && index === 0
                    Icon {
                        visible: clock
                        anchors.centerIn: parent
                        name: "clock"
                        scaleFactor: kb.unit
                        color: kb.textColor
                        opacity: 0.75
                    }
                    Image {
                        visible: !clock
                        anchors.fill: parent
                        sourceSize.width: 72
                        sourceSize.height: 72
                        smooth: true
                        opacity: 0.75
                        source: clock ? "" : L.emojiFile(L.EMOJI[index - (emojiPage.emojiData.recent ? 1 : 0)].icon)
                    }
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6 * kb.unit
                        onClicked: emojiGrid.positionViewAtIndex(emojiPage.emojiData.starts[index],
                                                                 GridView.Beginning)
                    }
                }
            }
        }

        Icon {
            x: 550 * kb.sx
            y: (422 - emojiPage.lift) * kb.sy
            name: "backspace"
            scaleFactor: kb.unit
            color: kb.textColor
            MouseArea {
                anchors.fill: parent
                anchors.margins: -14 * kb.unit
                onPressed: { kb.buzz(); kb.doBackspace() }
            }
        }
    }
}

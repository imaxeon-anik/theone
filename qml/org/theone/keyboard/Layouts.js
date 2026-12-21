.pragma library
.import "EmojiNames.js" as N
.import "Languages.js" as G

// All geometry is in "reference units": the keyboard is designed on a 618 x 495 canvas
// (the reference screenshot) and scaled to the real screen by Keyboard.qml.

var REF_W = 618
var REF_H = 495
var COMPACT_H = 420        // compact layout: no strip below the keys

var MARGIN = 9
var GAP = 9
var KEY_W = (REF_W - 2 * MARGIN - 9 * GAP) / 10   // 51.9
var PITCH = KEY_W + GAP                            // 60.9
var KEY_H = 64

var ROW_Y = [75, 156, 236, 316]
var ROW_H = [64, 64, 64, 65]
// Touch bands: a touch anywhere inside a band goes to the nearest key of that row,
// so the gaps between keys are never dead.
var BAND = [[66, 147], [147, 228], [228, 308], [308, 392], [392, REF_H]]

var SHIFT_X = 9, SHIFT_W = 70
var BKSP_X = 538, BKSP_W = 71
var ROW3_X = 100, ROW3_END = 517       // letters between shift and backspace

// Number pad (number and phone fields): no strip above, five rows of iOS-shaped keys
// (194 x 73, as on iPhone) in the compact height.
var PAD_Y = [9, 91, 173, 255, 337], PAD_H = 73
var PAD_BAND = [[0, 86.5], [86.5, 168.5], [168.5, 250.5], [250.5, 332.5], [332.5, COMPACT_H]]
var PAD_LETTERS = { "2": "ABC", "3": "DEF", "4": "GHI", "5": "JKL", "6": "MNO", "7": "PQRS", "8": "TUV", "9": "WXYZ" }

var STRIP_ICON = { cx: 60, cy: 437.5, size: 39 }

var ACCENTS = {
    "a": "àáâäæãåā", "c": "çćč", "e": "èéêëēėę", "i": "îïíīįì",
    "l": "ł", "n": "ñń", "o": "ôöòóœøōõ", "s": "ßśš", "u": "ûüùúū",
    "y": "ÿ", "z": "žźż"
}

function charRow(chars, x0, pitch, w, row) {
    var keys = []
    for (var i = 0; i < chars.length; ++i)
        keys.push({ type: "char", ch: chars[i], x: x0 + i * pitch, w: w, row: row })
    return keys
}

function spread(chars, row) {
    // Evenly fill the space between the two wide row-3 keys (numbers / symbols pages).
    var n = chars.length
    var w = (ROW3_END - ROW3_X - (n - 1) * GAP) / n
    return charRow(chars, ROW3_X, w + GAP, w, row)
}

// A row of letters: 10 keys fill the width, 9 sit half a key in, 11 (German, Swedish
// and so on) are narrower. The third row sits between shift and backspace.
function letterRow(chars, row) {
    var n = chars.length
    if (row === 2)
        return n === 7 ? charRow(chars, ROW3_X, PITCH, KEY_W, 2) : spread(chars, 2)
    if (n === 9)
        return charRow(chars, MARGIN + PITCH / 2, PITCH, KEY_W, row)
    var w = (REF_W - 2 * MARGIN - (n - 1) * GAP) / n
    return charRow(chars, MARGIN, w + GAP, w, row)
}

// With more than one language the strip below the keys holds the globe key, and the
// emoji key moves next to 123, as on iOS. Compact: no strip, so no globe (swipe on space
// switches language), and the emoji key always sits next to 123. emoji false: no emoji key.
// mic (a voice model is installed for the language): the dictation key, on the right of
// the strip, or in compact next to 123 and emoji, as on the iPhone SE.
function bottomRow(modeLabel, modeTarget, multi, compact, emoji, mic) {
    var keys
    if (compact && mic)
        keys = emoji ? [
            { type: "mode", label: modeLabel, target: modeTarget, x: 9, w: 70, row: 3 },
            { type: "emoji", x: 88, w: 70, row: 3 },
            { type: "mic", x: 167, w: 70, row: 3 },
            { type: "space", x: 246, w: 209, row: 3 },
            { type: "return", x: 465, w: 144, row: 3 }
        ] : [
            { type: "mode", label: modeLabel, target: modeTarget, x: 9, w: 70, row: 3 },
            { type: "mic", x: 88, w: 70, row: 3 },
            { type: "space", x: 167, w: 288, row: 3 },
            { type: "return", x: 465, w: 144, row: 3 }
        ]
    else if (emoji && (multi || compact))
        keys = [
            { type: "mode", label: modeLabel, target: modeTarget, x: 9, w: 70, row: 3 },
            { type: "emoji", x: 88, w: 70, row: 3 },
            { type: "space", x: 167, w: 288, row: 3 },
            { type: "return", x: 465, w: 144, row: 3 }
        ]
    else
        keys = [
            { type: "mode", label: modeLabel, target: modeTarget, x: 9, w: 142, row: 3 },
            { type: "space", x: 161, w: 294, row: 3 },
            { type: "return", x: 465, w: 144, row: 3 }
        ]
    if (!compact && multi)
        keys.push({ type: "globe", x: 9, w: 102, row: 4, bare: true })
    else if (!compact && emoji)
        keys.push({ type: "emoji", x: 9, w: 102, row: 4, bare: true })
    if (!compact && mic)
        keys.push({ type: "mic", x: REF_W - 9 - 102, w: 102, row: 4, bare: true, icx: REF_W - STRIP_ICON.cx })
    return keys
}

function accentsFor(ch, lang) {
    var extra = G.get(lang).accents
    if (extra && extra.hasOwnProperty(ch))
        return extra[ch]
    return ACCENTS[ch] || ""
}

function finish(keys, lang) {
    for (var i = 0; i < keys.length; ++i) {
        var k = keys[i]
        k.index = i
        if (k.pad) {
            k.y = PAD_Y[k.row] + (k.top || 0)
            k.h = PAD_H
        } else if (k.row < 4) {
            k.y = ROW_Y[k.row]
            k.h = ROW_H[k.row]
        } else {
            k.y = BAND[4][0]
            k.h = BAND[4][1] - BAND[4][0]
        }
        if (k.accents === undefined)
            k.accents = k.type === "char" ? accentsFor(k.ch, lang) : ""
    }
    return keys
}

// lang: a Languages.js code (default English); multi: more than one language is on;
// compact: the compact layout; emoji: false hides the emoji key (default shown);
// mic: the dictation key.
function keysFor(page, lang, multi, compact, emoji, padStrip, mic) {
    var keys
    compact = compact === true
    emoji = emoji !== false
    mic = mic === true
    if (page === "numpad" || page === "phonepad")
        return finish(padKeys(page === "phonepad", padStrip === true ? BAND[0][0] : 0, G.get(lang).abc || "ABC"), lang)
    if (page === "numbers") {
        keys = charRow("1234567890".split(""), MARGIN, PITCH, KEY_W, 0)
            .concat(charRow(["-", "/", ":", ";", "(", ")", "$", "&", "@", "\""], MARGIN, PITCH, KEY_W, 1))
            .concat([{ type: "mode", label: "#+=", target: "symbols", x: SHIFT_X, w: SHIFT_W, row: 2 }])
            .concat(spread([".", ",", "?", "!", "'"], 2))
            .concat([{ type: "backspace", x: BKSP_X, w: BKSP_W, row: 2 }])
            .concat(bottomRow(G.get(lang).abc || "ABC", "letters", multi, compact, emoji, mic))
    } else if (page === "symbols") {
        keys = charRow(["[", "]", "{", "}", "#", "%", "^", "*", "+", "="], MARGIN, PITCH, KEY_W, 0)
            .concat(charRow(["_", "\\", "|", "~", "<", ">", "€", "£", "¥", "•"], MARGIN, PITCH, KEY_W, 1))
            .concat([{ type: "mode", label: "123", target: "numbers", x: SHIFT_X, w: SHIFT_W, row: 2 }])
            .concat(spread([".", ",", "?", "!", "'"], 2))
            .concat([{ type: "backspace", x: BKSP_X, w: BKSP_W, row: 2 }])
            .concat(bottomRow(G.get(lang).abc || "ABC", "letters", multi, compact, emoji, mic))
    } else {
        var rows = G.get(lang).rows
        var r3 = rows[2].split("")
        keys = letterRow(rows[0].split(""), 0)
            .concat(letterRow(rows[1].split(""), 1))
        if (G.get(lang).evenRow3) {
            // Shift, the letters and backspace in equal keys, as wide as the rows above.
            var w = (REF_W - 2 * MARGIN - (r3.length + 1) * GAP) / (r3.length + 2)
            keys = keys.concat([{ type: "shift", x: MARGIN, w: w, row: 2 }])
                .concat(charRow(r3, MARGIN + w + GAP, w + GAP, w, 2))
                .concat([{ type: "backspace", x: MARGIN + (r3.length + 1) * (w + GAP), w: w, row: 2 }])
        } else {
            keys = keys.concat([{ type: "shift", x: SHIFT_X, w: SHIFT_W, row: 2 }])
                .concat(letterRow(r3, 2))
                .concat([{ type: "backspace", x: BKSP_X, w: BKSP_W, row: 2 }])
        }
        keys = keys.concat(bottomRow("123", "numbers", multi, compact, emoji, mic))
    }
    return finish(keys, lang)
}

// The iOS-style number pad: 1-9 in three columns, then the extra key, 0 and backspace,
// and a row with ABC and return. phone: + (hold for * and #); else . (hold for , and -).
// top: the strip above (paste / Cut | Copy), 0 when it is hidden.
function padKeys(phone, top, abc) {
    var w = (REF_W - 2 * MARGIN - 2 * GAP) / 3, keys = []
    for (var n = 1; n <= 9; ++n) {
        var c = String(n)
        keys.push({ type: "char", ch: c, sub: PAD_LETTERS[c] || "", x: MARGIN + ((n - 1) % 3) * (w + GAP),
                    w: w, row: Math.floor((n - 1) / 3), pad: true, top: top, accents: "" })
    }
    // As on iOS, the key left of 0 and backspace have no box (plain); the phone pad's
    // reads +*# (tap +, hold for * and #).
    keys.push({ type: "char", ch: phone ? "+" : ".", label: phone ? "+*#" : "", sub: "", x: MARGIN, w: w, row: 3,
                pad: true, top: top, plain: true, accents: phone ? "*#" : ",-" })
    keys.push({ type: "char", ch: "0", sub: "", x: MARGIN + w + GAP, w: w, row: 3, pad: true, top: top, accents: "" })
    keys.push({ type: "backspace", x: MARGIN + 2 * (w + GAP), w: w, row: 3, pad: true, top: top, plain: true })
    keys.push({ type: "mode", label: abc || "ABC", target: "letters", x: MARGIN, w: w, row: 4, pad: true, top: top })
    keys.push({ type: "return", x: MARGIN + w + GAP, w: 2 * w + GAP, row: 4, pad: true, top: top })
    return keys
}

function bandOf(y, bands) {
    bands = bands || BAND
    for (var r = 0; r < bands.length; ++r)
        if (y >= bands[r][0] && y < bands[r][1])
            return r
    return -1
}

// x, y in reference units. Returns the key object or null. Compact: the few units below
// the bottom row belong to it.
function hitTest(keys, x, y, compact) {
    var pad = keys.length > 0 && keys[0].pad === true
    var row = bandOf(pad ? y - (keys[0].top || 0) : y, pad ? PAD_BAND : BAND)
    if (compact && row === 4 && !pad)
        row = 3
    if (row < 0)
        return null
    var best = null, bestDist = 1e9
    for (var i = 0; i < keys.length; ++i) {
        var k = keys[i]
        if (k.row !== row)
            continue
        var d = x < k.x ? k.x - x : (x > k.x + k.w ? x - (k.x + k.w) : 0)
        if (d < bestDist) {
            bestDist = d
            best = k
        }
    }
    // The bottom strip's keys (emoji or globe left, mic right) answer only on themselves.
    if (best && best.row === 4 && bestDist > 0 && !pad)
        return null
    return best
}

var EMOJI = [
    { icon: "😀", list: "😀 😃 😄 😁 😆 😅 😂 🤣 😊 😇 🙂 🙃 😉 😌 😍 🥰 😘 😗 😙 😚 😋 😛 😝 😜 🤪 🤨 🧐 🤓 😎 🥸 🤩 🥳 😏 😒 😞 😔 😟 😕 🙁 😣 😖 😫 😩 🥺 😢 😭 😤 😠 😡 🤬 🤯 😳 🥵 🥶 😱 😨 😰 😥 😓 🤗 🤔 🤭 🤫 🤥 😶 😐 😑 😬 🙄 😯 😦 😧 😮 😲 🥱 😴 🤤 😪 😵 🤐 🥴 🤢 🤮 🤧 😷 🤒 🤕 🤑 🤠 😈 👿 👹 👺 🤡 💩 👻 💀 👽 🤖 🎃" },
    { icon: "👍", list: "👋 🤚 🖐 ✋ 🖖 👌 🤌 🤏 ✌️ 🤞 🤟 🤘 🤙 👈 👉 👆 👇 ☝️ 👍 👎 ✊ 👊 🤛 🤜 👏 🙌 👐 🤲 🤝 🙏 💪 👀 👁 👅 👄 💋 🧠 👶 🧒 👦 👧 🧑 👱 👨 🧔 👩 🧓 👴 👵 🙍 🙎 🙅 🙆 💁 🙋 🙇 🤦 🤷 💃 🕺 👯 🚶 🏃 ❤️ 🧡 💛 💚 💙 💜 🖤 🤍 🤎 💔 ❣️ 💕 💞 💓 💗 💖 💘 💝" },
    { icon: "🐶", list: "🐶 🐱 🐭 🐹 🐰 🦊 🐻 🐼 🐨 🐯 🦁 🐮 🐷 🐸 🐵 🙈 🙉 🙊 🐔 🐧 🐦 🐤 🦆 🦅 🦉 🦇 🐺 🐗 🐴 🦄 🐝 🐛 🦋 🐌 🐞 🐜 🐢 🐍 🦎 🐙 🦑 🦐 🦀 🐡 🐠 🐟 🐬 🐳 🐋 🦈 🐊 🐅 🐆 🦓 🦍 🐘 🦛 🦏 🐪 🐫 🦒 🐃 🐂 🐄 🐎 🐖 🐏 🐑 🐐 🦌 🐕 🐈 🐓 🦃 🕊 🐇 🐁 🌵 🎄 🌲 🌳 🌴 🌱 🌿 🍀 🍁 🍂 🍃 🌷 🌹 🌺 🌸 🌼 🌻 🌞 🌝 🌚 🌙 ⭐ 🌟 ✨ ⚡ 🔥 🌈 ☀️ ⛅ ☁️ 🌧 ⛄ ❄️ 💧 🌊" },
    { icon: "🍔", list: "🍏 🍎 🍐 🍊 🍋 🍌 🍉 🍇 🍓 🫐 🍈 🍒 🍑 🥭 🍍 🥥 🥝 🍅 🍆 🥑 🥦 🥬 🥒 🌶 🌽 🥕 🧄 🧅 🥔 🍠 🥐 🥯 🍞 🥖 🧀 🥚 🍳 🥞 🧇 🥓 🥩 🍗 🍖 🌭 🍔 🍟 🍕 🥪 🌮 🌯 🥗 🍝 🍜 🍲 🍛 🍣 🍱 🥟 🍤 🍙 🍚 🍘 🍥 🍢 🍡 🍧 🍨 🍦 🥧 🧁 🍰 🎂 🍮 🍭 🍬 🍫 🍿 🍩 🍪 🥛 ☕ 🍵 🧃 🥤 🍺 🍻 🥂 🍷 🥃 🍸 🍹" },
    { icon: "⚽", list: "⚽ 🏀 🏈 ⚾ 🥎 🎾 🏐 🏉 🥏 🎱 🏓 🏸 🏒 🏑 🥍 🏏 ⛳ 🏹 🎣 🥊 🥋 ⛸ 🎿 🛷 🏂 🏋️ 🤸 🤺 🏇 🧘 🏄 🏊 🚣 🧗 🚴 🏆 🥇 🥈 🥉 🏅 🎖 🎗 🎫 🎟 🎪 🎭 🎨 🎬 🎤 🎧 🎼 🎹 🥁 🎷 🎺 🎸 🎻 🎲 ♟ 🎯 🎳 🎮 🎰 🧩 🚗 🚕 🚙 🚌 🚎 🏎 🚓 🚑 🚒 🚐 🚚 🚛 🚜 🛵 🏍 🚲 🛴 🚨 🚔 🚍 🚘 🚖 🚡 🚠 🚟 🚃 🚋 🚞 🚝 🚄 🚅 🚈 🚂 🚆 🚇 🚊 🚉 ✈️ 🛫 🛬 🚀 🛸 🚁 ⛵ 🚤 🛥 🛳 ⛴ 🚢 ⚓ 🗺 🗽 🗼 🏰 🏯 🏟 🎡 🎢 🎠 ⛲ 🏖 🏝 🏜 🌋 ⛰ 🏔 🗻 🏕 ⛺ 🏠 🏡" },
    { icon: "💡", list: "⌚ 📱 💻 ⌨️ 🖥 🖨 🖱 💾 💿 📷 📹 🎥 📞 ☎️ 📺 📻 🎙 ⏰ ⌛ ⏳ 📡 🔋 🔌 💡 🔦 🕯 💸 💵 💶 💷 💰 💳 💎 ⚖️ 🔧 🔨 🛠 ⛏ 🔩 ⚙️ 🧱 🧲 🔫 💣 🔪 🗡 ⚔️ 🛡 🔮 💈 💊 💉 🧬 🦠 🌡 🧹 🧺 🧻 🚽 🚿 🛁 🔑 🗝 🚪 🛋 🛏 🖼 🛍 🛒 🎁 🎈 🎏 🎀 🎊 🎉 ✉️ 📩 📨 📧 💌 📦 📫 📜 📄 📑 📊 📈 📉 📅 📆 📇 📋 📁 📂 📰 📓 📔 📒 📕 📗 📘 📙 📚 📖 🔖 🔗 📎 📐 📏 📌 📍 ✂️ 🖊 🖋 ✒️ 🖌 🖍 📝 ✏️ 🔍 🔎 🔏 🔐 🔒 🔓" },
    { icon: "❤️", list: "❤️ 💯 💢 💥 💫 💦 💨 🕳 💬 💭 💤 ✅ ☑️ ✔️ ❌ ❎ ➕ ➖ ➗ ✖️ ♾ ‼️ ⁉️ ❓ ❔ ❕ ❗ 〰️ © ® ™ #️⃣ *️⃣ 0️⃣ 1️⃣ 2️⃣ 3️⃣ 4️⃣ 5️⃣ 6️⃣ 7️⃣ 8️⃣ 9️⃣ 🔟 🔠 🔡 🔢 🔣 🔤 🅰️ 🆎 🅱️ 🆑 🆒 🆓 ℹ️ 🆔 Ⓜ️ 🆕 🆖 🅾️ 🆗 🅿️ 🆘 🆙 🆚 🔴 🟠 🟡 🟢 🔵 🟣 ⚫ ⚪ 🟤 🔺 🔻 🔸 🔹 🔶 🔷 🔳 🔲 ▪️ ▫️ ◾ ◽ ◼️ ◻️ ⬛ ⬜ 🔈 🔇 🔉 🔊 🔔 🔕 📣 📢 ♻️ ⚠️ 🚸 ⛔ 🚫 🚳 🚭 🚯 🚱 🚷 🔞 ☢️ ☣️ ⬆️ ↗️ ➡️ ↘️ ⬇️ ↙️ ⬅️ ↖️ ↕️ ↔️ ↩️ ↪️ 🔃 🔄 🔙 🔚 🔛 🔜 🔝" }
]

// Colour picture for an emoji (Noto Emoji 3D, see scripts/fetch_emoji.py): code points
// in hex without FE0F, joined by "_". Qt 5.6 cannot draw colour emoji fonts.
function emojiFile(e) {
    var parts = []
    for (var i = 0; i < e.length; ++i) {
        var c = e.charCodeAt(i)
        if (c >= 0xD800 && c <= 0xDBFF && i + 1 < e.length) {
            c = (c - 0xD800) * 0x400 + (e.charCodeAt(i + 1) - 0xDC00) + 0x10000
            ++i
        }
        if (c === 0xFE0F)
            continue
        var h = c.toString(16)
        while (h.length < 4)
            h = "0" + h
        parts.push(h)
    }
    return "emoji/" + parts.join("_") + ".png"
}

function emojiList() {
    var all = [], starts = []
    for (var c = 0; c < EMOJI.length; ++c) {
        starts.push(all.length)
        all = all.concat(EMOJI[c].list.split(" "))
    }
    return { all: all, starts: starts }
}

// Most used, for the front of the emoji page. Highest count first, and the one
// used last when the counts match. 30 fills the iPhone's first screen; here it
// stays on the first screen with the smileys still in view.
var EMOJI_TOP = 30
function topEmoji(rows) {
    var list = []
    for (var i = 0; i < rows.length; ++i)
        if (rows[i].n > 0)
            list.push(rows[i])
    list.sort(function (a, b) { return b.n - a.n || b.t - a.t })
    var out = []
    for (var j = 0; j < list.length && j < EMOJI_TOP; ++j)
        out.push(list[j].e)
    return out
}

// The grid. recent empty: the seven groups, and starts[i] is group i.
// Otherwise group 0 is the most used, and the seven follow. rows is how many
// emoji fit down a column. Blank cells finish that column so the smileys
// start at the top of the next one.
function emojiPage(recent, rows) {
    var all = [], starts = []
    var has = recent && recent.length > 0
    if (has) {
        starts.push(0)
        all = all.concat(recent)
        var down = rows > 1 ? rows : 5
        var extra = (down - (all.length % down)) % down
        for (var p = 0; p < extra; ++p)
            all.push("")
    }
    for (var c = 0; c < EMOJI.length; ++c) {
        starts.push(all.length)
        all = all.concat(EMOJI[c].list.split(" "))
    }
    return { all: all, starts: starts, recent: !!has }
}

// Emoji search. Every word of the query must start a word of the emoji's name or of
// one of its keywords; name matches rank above keyword matches, and emoji keep their
// page order otherwise. Returns up to max emoji. In another language both its words
// and the English ones are searched ("herz" and "heart").
var searchIndexes = {}     // language -> index
var emojiNames = {}        // language -> NAMES, other than English (Keyboard.qml registers them)

function registerEmojiNames(lang, names) {
    emojiNames[lang] = names
    delete searchIndexes[lang]
}

// Lower case, accents off (from ACCENTS: "piña" -> "pina"; œ, æ, ß as two letters),
// apostrophes dropped ("i’m" -> "im").
var plainOf = null
function foldSearch(s) {
    if (!plainOf) {
        plainOf = {}
        for (var base in ACCENTS)
            for (var i = 0; i < ACCENTS[base].length; ++i)
                plainOf[ACCENTS[base].charAt(i)] = base
        plainOf["ō"] = "o"
        // Letters typed as two: "coeur" finds "cœur", "strasse" finds "straße".
        plainOf["œ"] = "oe"
        plainOf["æ"] = "ae"
        plainOf["ß"] = "ss"
    }
    var out = ""
    s = s.toLowerCase()
    for (var j = 0; j < s.length; ++j) {
        var c = s.charAt(j)
        if (c === "'" || c === "\u2019")
            continue
        out += plainOf[c] || c
    }
    return out
}

function wordsOf(s) {
    return foldSearch(s).split(/[\s\-:,.!?\u201C\u201D"()]+/).filter(function (w) { return w !== "" })
}

function emojiSearchIndex(lang) {
    if (!lang || !emojiNames[lang])
        lang = "en"
    if (searchIndexes[lang])
        return searchIndexes[lang]
    var index = [], local = lang !== "en" ? emojiNames[lang] : null
    var all = emojiList().all
    for (var i = 0; i < all.length; ++i) {
        var lists = []
        if (local && local[all[i]])
            lists.push(local[all[i]].split("|"))
        if (N.NAMES[all[i]])
            lists.push(N.NAMES[all[i]].split("|"))
        if (lists.length === 0)
            continue
        var names = [], nameWords = [], kw = []
        for (var l = 0; l < lists.length; ++l) {
            names.push(foldSearch(lists[l][0]))
            nameWords = nameWords.concat(wordsOf(lists[l][0]))
            for (var j = 1; j < lists[l].length; ++j)
                kw = kw.concat(wordsOf(lists[l][j]))
        }
        // Word count of the first (own language) name, for the shorter-name tie-break.
        index.push({ e: all[i], names: names, nameWords: nameWords, words: kw,
                     size: wordsOf(lists[0][0]).length })
    }
    searchIndexes[lang] = index
    return index
}

// 2 if a word of list is t, 1 if one starts with t, else 0.
function startsAny(list, t) {
    var best = 0
    for (var i = 0; i < list.length; ++i)
        if (list[i].indexOf(t) === 0) {
            if (list[i] === t)
                return 2
            best = 1
        }
    return best
}

function searchEmoji(query, max, lang) {
    var q = foldSearch(query).replace(/^\s+|\s+$/g, "")
    var tokens = wordsOf(q)
    if (tokens.length === 0)
        return []
    var idx = emojiSearchIndex(lang), found = []
    for (var i = 0; i < idx.length; ++i) {
        var it = idx[i], score = 0
        for (var t = 0; t < tokens.length; ++t) {
            var inName = startsAny(it.nameWords, tokens[t])
            var s = inName ? 2 + inName : startsAny(it.words, tokens[t])
            if (s === 0) {
                score = -1
                break
            }
            score += s
        }
        if (score < 0)
            continue
        if (it.names.indexOf(q) >= 0)
            score += 20
        // Shorter names are the plainer emoji: "red heart" before "smiling face with heart-eyes".
        score -= 0.1 * it.size
        found.push({ e: it.e, score: score, order: i })
    }
    found.sort(function (a, b) { return b.score - a.score || a.order - b.order })
    return found.slice(0, max || 60).map(function (f) { return f.e })
}

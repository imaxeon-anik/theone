.pragma library
.import QtQuick.LocalStorage 2.0 as LS

// Learned words in an SQLite database of their own (Qt's LocalStorage, under
// ~/.local/share/<the app>/QML/OfflineStorage). Until 0.9.8 they were JSON strings in dconf,
// which is a single file shared by every app: rewriting it every few seconds was bad for all
// of them.
//   words: a word's count and its own spelling ("iPhone"), per language
//   pairs: how often one word followed another
//   meta:  "forget", the last Forget remembered words request handled (Settings counts them up)
//   emoji: how often an emoji was tapped, and when. Forget remembered words leaves this.
// Predict.js keeps the words in memory while typing; only what changed is written here.

var db = null
var failed = false

function open() {
    if (db || failed)
        return db
    try {
        db = LS.LocalStorage.openDatabaseSync("theone-learned", "", "theOne learned words", 5000000)
        db.transaction(function (tx) {
            tx.executeSql("CREATE TABLE IF NOT EXISTS words (lang TEXT, word TEXT, count INTEGER, spelling TEXT, PRIMARY KEY (lang, word))")
            tx.executeSql("CREATE TABLE IF NOT EXISTS pairs (lang TEXT, prev TEXT, next TEXT, count INTEGER, PRIMARY KEY (lang, prev, next))")
            tx.executeSql("CREATE TABLE IF NOT EXISTS meta (key TEXT PRIMARY KEY, value TEXT)")
            tx.executeSql("CREATE TABLE IF NOT EXISTS emoji (emoji TEXT PRIMARY KEY, count INTEGER, used INTEGER)")
        })
    } catch (e) {
        // Typing still works, from memory; nothing is kept for the next start.
        console.warn("theOne: can't open the learned words database: " + e)
        db = null
        failed = true
    }
    return db
}

// A language's learned words, as Predict.js keeps them: { w: {word: n}, f: {word: spelling}, b: {prev: {next: n}} }.
function load(lang) {
    var d = { w: {}, f: {}, b: {} }
    if (!open())
        return d
    try {
        db.readTransaction(function (tx) {
            var r = tx.executeSql("SELECT word, count, spelling FROM words WHERE lang = ?", [lang])
            for (var i = 0; i < r.rows.length; ++i) {
                var row = r.rows.item(i)
                d.w[row.word] = row.count
                if (row.spelling)
                    d.f[row.word] = row.spelling
            }
            r = tx.executeSql("SELECT prev, next, count FROM pairs WHERE lang = ?", [lang])
            for (var j = 0; j < r.rows.length; ++j) {
                var p = r.rows.item(j)
                if (!d.b.hasOwnProperty(p.prev))
                    d.b[p.prev] = {}
                d.b[p.prev][p.next] = p.count
            }
        })
    } catch (e) {
        console.warn("theOne: can't read learned words: " + e)
    }
    return d
}

// Write what changed (Predict.takeChanges()): a word or pair whose count is 0 is deleted.
function save(lang, ch) {
    if (!open() || (ch.words.length === 0 && ch.pairs.length === 0))
        return
    try {
        db.transaction(function (tx) {
            for (var i = 0; i < ch.words.length; ++i) {
                var w = ch.words[i]
                if (w.count > 0)
                    tx.executeSql("INSERT OR REPLACE INTO words VALUES (?, ?, ?, ?)", [lang, w.word, w.count, w.spelling || ""])
                else
                    tx.executeSql("DELETE FROM words WHERE lang = ? AND word = ?", [lang, w.word])
            }
            for (var j = 0; j < ch.pairs.length; ++j) {
                var p = ch.pairs[j]
                if (p.count > 0)
                    tx.executeSql("INSERT OR REPLACE INTO pairs VALUES (?, ?, ?, ?)", [lang, p.prev, p.next, p.count])
                else
                    tx.executeSql("DELETE FROM pairs WHERE lang = ? AND prev = ? AND next = ?", [lang, p.prev, p.next])
            }
        })
    } catch (e) {
        console.warn("theOne: can't save learned words: " + e)
    }
}

// The words a language had in dconf (JSON, until 0.9.8). Nothing is imported for a
// language that already has words here. Returns whether the JSON could be read.
function importJson(lang, json) {
    var d
    try {
        d = JSON.parse(json)
    } catch (e) {
        return false
    }
    if (!open())
        return false
    try {
        var has = false
        db.readTransaction(function (tx) {
            has = tx.executeSql("SELECT 1 FROM words WHERE lang = ? LIMIT 1", [lang]).rows.length > 0
        })
        if (has)
            return true
        var words = [], pairs = []
        for (var w in d.w || {})
            words.push({ word: w, count: d.w[w], spelling: (d.f || {})[w] || "" })
        for (var prev in d.b || {})
            for (var next in d.b[prev])
                pairs.push({ prev: prev, next: next, count: d.b[prev][next] })
        save(lang, { words: words, pairs: pairs })
    } catch (e2) {
        console.warn("theOne: can't import learned words: " + e2)
        return false
    }
    return true
}

// How many words are learned, in every language (Settings shows it).
function count() {
    var n = 0
    if (!open())
        return n
    try {
        db.readTransaction(function (tx) {
            n = tx.executeSql("SELECT COUNT(*) AS n FROM words").rows.item(0).n
        })
    } catch (e) {
    }
    return n
}

// Forget remembered words. Emoji counts stay.
function clear() {
    if (!open())
        return
    try {
        db.transaction(function (tx) {
            tx.executeSql("DELETE FROM words")
            tx.executeSql("DELETE FROM pairs")
        })
    } catch (e) {
        console.warn("theOne: can't clear learned words: " + e)
    }
}

// One row per emoji that has been tapped: { e, n, t } (count, last used, in ms).
function emojiRows() {
    var rows = []
    if (!open())
        return rows
    try {
        db.readTransaction(function (tx) {
            var r = tx.executeSql("SELECT emoji, count, used FROM emoji")
            for (var i = 0; i < r.rows.length; ++i) {
                var row = r.rows.item(i)
                rows.push({ e: row.emoji, n: Number(row.count), t: Number(row.used) })
            }
        })
    } catch (e) {
        console.warn("theOne: can't read emoji counts: " + e)
    }
    return rows
}

// A tap in the emoji grid or in search.
function noteEmoji(e) {
    if (!e || !open())
        return
    var now = Date.now()
    try {
        db.transaction(function (tx) {
            tx.executeSql("INSERT OR REPLACE INTO emoji (emoji, count, used) VALUES (?, COALESCE((SELECT count FROM emoji WHERE emoji = ?), 0) + 1, ?)",
                          [e, e, now])
        })
    } catch (err) {
        console.warn("theOne: can't save an emoji count: " + err)
    }
}

// Tests start from an empty table. Forget remembered words does not call this.
function clearEmoji() {
    if (!open())
        return
    try {
        db.transaction(function (tx) {
            tx.executeSql("DELETE FROM emoji")
        })
    } catch (e) {
        console.warn("theOne: can't clear emoji counts: " + e)
    }
}

function getMeta(key) {
    var v = ""
    if (!open())
        return v
    try {
        db.readTransaction(function (tx) {
            var r = tx.executeSql("SELECT value FROM meta WHERE key = ?", [key])
            if (r.rows.length > 0)
                v = r.rows.item(0).value
        })
    } catch (e) {
    }
    return v
}

function setMeta(key, value) {
    if (!open())
        return
    try {
        db.transaction(function (tx) {
            tx.executeSql("INSERT OR REPLACE INTO meta VALUES (?, ?)", [key, String(value)])
        })
    } catch (e) {
    }
}

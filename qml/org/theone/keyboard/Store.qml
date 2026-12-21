import QtQuick 2.6
import QtQml 2.2
import Nemo.Configuration 1.0
import "Languages.js" as G

// Settings, kept in dconf between restarts. Loaded by Keyboard.qml through a Loader so the
// keyboard still runs where Nemo.Configuration is missing. Learned words are in their own
// database (LearnedDb.js); dconf only has their count and the Forget requests, for Settings.
Item {
    id: store
    property alias ambience: amb.value   // "off", "accent" or "full"
    property alias themeFont: tf.value   // Sailfish style: Sailfish's font (true) or Inter
    ConfigurationValue {
        id: tf
        key: "/apps/theone-keyboard/sailfish-font"
        defaultValue: true
    }
    property alias wideKeys: wk.value    // key size: false = standard, true = wide
    ConfigurationValue {
        id: wk
        key: "/apps/theone-keyboard/wide-keys"
        defaultValue: false
    }
    property alias tallKeys: tk.value    // key size "Wide + Tall": the keyboard 10% taller
    ConfigurationValue {
        id: tk
        key: "/apps/theone-keyboard/tall-keys"
        defaultValue: false
    }
    property alias autoCorrect: ac.value         // Auto-Correction: fix typed words on space / punctuation
    ConfigurationValue {
        id: ac
        key: "/apps/theone-keyboard/auto-correct"
        defaultValue: true
    }
    property alias customKeys: ck.value          // a row of the user's own keys instead of the suggestion bar
    ConfigurationValue {
        id: ck
        key: "/apps/theone-keyboard/custom-keys"
        defaultValue: false
    }
    property alias customKeysChars: ckc.value    // its keys: up to 6 single characters
    ConfigurationValue {
        id: ckc
        key: "/apps/theone-keyboard/custom-keys-chars"
        defaultValue: ",.?!'-"
    }
    property alias swipe: sw.value       // swipe typing on (true) or off
    ConfigurationValue {
        id: sw
        key: "/apps/theone-keyboard/swipe"
        defaultValue: false
    }
    property alias background: bgv.value   // Sailfish style background: 0 see-through .. 100 solid; -1 the default
    ConfigurationValue {
        id: bgv
        key: "/apps/theone-keyboard/background"
        defaultValue: -1
    }
    property alias clipHistory: chv.value   // clipboard history: 1 off, or 2-5 copies
    ConfigurationValue {
        id: chv
        key: "/apps/theone-keyboard/clipboard-history"
        defaultValue: 1
    }
    property alias compact: cmp.value    // compact layout: no strip below the keys
    ConfigurationValue {
        id: cmp
        key: "/apps/theone-keyboard/compact"
        defaultValue: false
    }
    property alias emojiKey: ek.value    // the emoji key shown (true) or hidden
    ConfigurationValue {
        id: ek
        key: "/apps/theone-keyboard/emoji-key"
        defaultValue: true
    }
    property alias keyVibration: kv.value  // a short vibration on key press (system setting permitting)
    ConfigurationValue {
        id: kv
        key: "/apps/theone-keyboard/key-vibration"
        defaultValue: true
    }
    property alias debug: dbg.value      // log what the keyboard sees (theone-keyboard debug on)
    ConfigurationValue {
        id: dbg
        key: "/apps/theone-keyboard/debug"
        defaultValue: false
    }
    ConfigurationValue {
        id: amb
        key: "/apps/theone-keyboard/ambience"
        defaultValue: "off"
    }
    property alias languages: langs.value  // the languages turned on: "en,de"
    ConfigurationValue {
        id: langs
        key: "/apps/theone-keyboard/languages"
        defaultValue: "en"
    }
    property alias language: lang.value    // the one in use
    ConfigurationValue {
        id: lang
        key: "/apps/theone-keyboard/language"
        defaultValue: "en"
    }
    property alias voiceModels: vm.value   // languages with a voice model installed: "en" (theone-voice writes it)
    ConfigurationValue {
        id: vm
        key: "/apps/theone-keyboard/voice-models"
        defaultValue: ""
    }

    property alias learnedCount: lc.value  // how many words are learned (Settings shows it)
    ConfigurationValue {
        id: lc
        key: "/apps/theone-keyboard/learned-count"
        defaultValue: 0
    }
    property alias forget: fg.value        // Settings counts it up for Forget remembered words
    ConfigurationValue {
        id: fg
        key: "/apps/theone-keyboard/forget"
        defaultValue: 0
    }

    // Learned words as they were kept until 0.9.8, one JSON string per language
    // (.../learned for English, .../learned-de, ...). Read once into the database, then emptied.
    function learned(code) {
        var i = G.ORDER.indexOf(code)
        var o = i >= 0 ? learnedValues.objectAt(i) : null
        return o ? String(o.value) : ""
    }
    function setLearned(code, v) {
        var i = G.ORDER.indexOf(code)
        var o = i >= 0 ? learnedValues.objectAt(i) : null
        if (o)
            o.value = v
    }
    Instantiator {
        id: learnedValues
        model: G.ORDER
        delegate: ConfigurationValue {
            key: modelData === "en" ? "/apps/theone-keyboard/learned" : "/apps/theone-keyboard/learned-" + modelData
            defaultValue: ""
        }
    }
}

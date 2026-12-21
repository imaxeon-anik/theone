# theOne

An iOS-style on-screen keyboard for Sailfish OS, built as a Maliit input method plugin.
Its dark look is modelled on the iPhone keyboard.

theOne is an independent project, not affiliated with or endorsed by Apple. iOS and iPhone
are trademarks of Apple Inc. theOne uses no Apple artwork or fonts: the font is Inter and
the emoji are Google's Noto Emoji.

| theOne Classic | Sailfish style |
| --- | --- |
| ![theOne Classic: dark rounded keys with the suggestion bar](docs/classic.png) | ![Sailfish style: Silica-like key edges and the highlight colour over the ambience](docs/sailfish.png) |
| **Compact layout** | **Compact layout with the emoji key** |
| ![Compact layout: no strip below the keys, so the keyboard is shorter](docs/compact.png) | ![Compact layout with the emoji key next to 123](docs/compact-emoji.png) |

- Solid rounded keys, magnified letter balloon while pressing
- Shift: tap for one capital, double-tap for caps lock; automatic capitals at sentence start
- Double space types ". "
- Long-press a letter for accents; hold the space bar, then slide, to move the cursor (also up and down; rest at the keyboard's edge to keep it moving)
- Suggestion bar like iOS: the typed word in quotes, the autocorrection
  highlighted, and next-word predictions after a space
- Copy and paste: a **Paste** chip on the left of the suggestion bar whenever the clipboard
  has text: tap to paste, swipe to paste and delete the copy (for passwords), hold for
  Delete latest copy. **Cut** and **Copy** while text is selected
- Clipboard history (optional, Settings → Clipboard history): hold the Paste chip to pick one
  of up to 5 recent copies, or Clear clipboard. Kept in memory only, never shown in password
  fields; a copy another app clears (a password app does) leaves it too. The keyboard only
  sees the clipboard while it is open, so of copies made with it closed only the latest is
  kept. How it all works, passwords included: [docs/clipboard.md](docs/clipboard.md)
- Autocorrect on space, punctuation and return; backspace right after a correction
  undoes it, and the keyboard then keeps that word
- Learns your words and which word tends to follow which, kept in a small SQLite database
  under `~/.local/share/maliit-server/` (words learned with 0.9.8 or earlier are moved there
  from dconf the first time the new version starts)
- No suggestions or autocorrect in password, URL, e-mail and number fields
- Number (`123`), symbol (`#+=`) and emoji pages; slide from `123` onto a symbol and let go to type
  it and return to the letters, as on iOS
- An iOS-style number pad in number and phone fields (hold `.` for `,` and `-`, hold `+` for `*` `#`)
- Emoji search: tap **Search Emoji** on the emoji page and type a word ("pizza", "heart")
- Thirteen languages, each with its own keys, suggestions, autocorrect, learned words
  and emoji search (see [Languages](#languages)); a globe key (or, in the compact layout, a
  swipe on the space bar) switches between the ones you turn on. With one language, as in
  the pictures above, there is no globe key
- Optional Sailfish style that follows your ambience, and Wide or Wide + Tall key sizes (see below)
- Settings page: **Settings → System → theOne keyboard**, or hold the globe (where there is
  none, the emoji key or `123`) and choose **Keyboard Settings…**, as on iOS
- Optional swipe typing: slide across the letters to write a word (off by default)
- Compact layout: no strip below the keys, so the keyboard is shorter; swipe left or
  right on the space bar to switch language (`theone-keyboard compact on|off`)
- Emoji key can be hidden (`theone-keyboard emoji on|off`)
- Optional custom keys: a row of up to 6 keys of your choice in place of the suggestion bar
- Auto-Correction can be turned off, keeping the suggestions (`theone-keyboard autocorrect on|off`)
- Key vibration that follows the phone's touch-vibration setting, and can be turned off
  for the keyboard alone (`theone-keyboard vibration on|off`)
- Optional voice typing (English for now), offline on the phone: install the
  `theone-keyboard-voice` package, download the model in Settings → Languages, then tap the
  mic key. Models, sizes and licences: [docs/voice-models.md](docs/voice-models.md)

Tested on a Sony Xperia 10 V running Sailfish OS 5, plus the desktop preview and a
fake-Maliit test harness.

![The settings page: style, background, key size, compact layout, emoji key, languages, swipe typing, key vibration, Auto-Correction, custom keys and learned words](docs/settings.png)

![Emoji page with colour emoji, and an emoji search for "heart"](docs/emoji.png)

## Build

The RPM is built on the `sfbuild` VM (Sailfish SDK, target SailfishOS-5.1.0.11):

```bash
scripts/build-rpm.sh
```

The RPM is written to `RPMS/`.

## Install and turn on

Download the `.rpm` from the [releases page](https://github.com/imaxeon-anik/theone/releases),
copy it to the phone (developer mode on) and install it:

```bash
devel-su zypper --non-interactive --no-gpg-checks in theone-keyboard-*.aarch64.rpm
```

Then turn it on in **Settings → System → theOne keyboard**, or as your normal user (not root):

```bash
theone-keyboard on
```

Back to the stock keyboard:

```bash
theone-keyboard off
```

## Style

Two looks, picked in **Settings → System → theOne keyboard** or with the command below.
The keys keep their size, place and behaviour in both; only colours, font and drawing change.

```bash
theone-keyboard style classic    # theOne Classic: dark rounded keys (default)
theone-keyboard style sailfish   # Silica-like keys in the ambience's colours and font
```

The Sailfish style keeps the iOS layout but draws it the Sailfish way: a hint of glass in
each key with Silica-like edges, the Sailfish font, and the ambience's highlight colour for
what is active (the chosen suggestion, the return key, the pressed letter, menu picks).

**Background** (Settings, Sailfish style only, or `theone-keyboard background 0-100|auto`):
from see-through to solid, for more contrast over busy wallpapers.

**Key size** (Settings, or `theone-keyboard keys standard|wide|tall`): Wide draws every key a
little bigger, with the gaps narrowed from 9 to 6 units. Touches still go to the nearest
key, so the area each key responds to is the same in both sizes. Wide + Tall also makes
the whole keyboard 10% taller (text and icons keep their size), so the keys are bigger to
hit; it covers a little more of the screen.

**Auto-Correction** (Settings, or `theone-keyboard autocorrect on|off`): on by default. Off,
space and punctuation never replace a word; the suggestion bar still shows suggestions to
tap. Swiped words are never corrected, so swipe typing is the same either way.

**Custom keys** (Settings, or `theone-keyboard customkeys on|off` and
`theone-keyboard customkeys-keys ',.?!-/'`): a row of your own keys instead of the suggestion
bar, up to 6 single characters (special keys such as Tab or the arrows are not supported
yet). Suggestions are not shown while it is on; autocorrect still works (if Auto-Correction
is on), and backspace right after a correction still undoes it. The right side of the row keeps Cut and Copy while text
is selected, and the Paste chip when there is something to paste. Off by default.

![Custom keys: a row of , . ? ! in place of the suggestion bar, with the Paste chip on the right](docs/custom-keys.png)

**Swipe typing** (Settings, or `theone-keyboard swipe on|off`): slide your finger from
letter to letter without lifting it. theOne writes the most likely word and puts its next
guesses in the suggestion bar; tap one to swap it in. The next swipe adds the space by
itself, and backspace right after a swipe removes the whole word. A slide shorter than
about one key still just moves to the neighbouring letter, so for two-letter words on
neighbouring keys ("as", "we") tap instead. Swiping is off in password, e-mail and
number fields.

## Languages

English, Deutsch, Français, Español, Italiano, Português (Brasil), Nederlands, Svenska,
Dansk, Norsk bokmål, Suomi, Русский and Українська. Turn on the ones you write in under
**Settings → System → theOne keyboard → Languages**, or:

```bash
theone-keyboard languages en,de,fr
```

With two or more, a globe key appears below the keys and the emoji key moves next to
`123`, as on iOS. Tap the globe for the next language, or hold it and slide to one. The
space bar shows the language in use. In the compact layout there is no globe: swipe left
or right on the space bar instead.

Each language has the iPhone's layout for it: QWERTZ with ü, ö and ä for German, AZERTY
with an apostrophe key for French, ñ for Spanish, å, ä and ö (or æ and ø) for the Nordic
languages, ЙЦУКЕН with ё on a held е and ъ on a held ь for Russian, і, ї, є, ґ and an
apostrophe key (ʼ) for Ukrainian. Suggestions and
autocorrect add missing accents ("tres" → "très", "nao" → "não"), capitalise German nouns
("haus" → "Haus"), and leave French and Italian elisions alone ("l'école"). Swipe typing
uses the language's keys, and emoji search understands its words as well as English ones
("herz", "cœur").

## Troubleshooting

If the keyboard ever fails to appear, run `theone-keyboard off` over SSH or from a
terminal with a hardware keyboard. Uninstalling the RPM also restores the stock keyboard.

## Develop

- `scripts/preview.sh` renders every keyboard state to `preview/out/` on the VM.
- `python3 scripts/compare.py` compares the letter page with a reference screenshot of your
  own at `preview/local/reference.png` (kept out of the repo).
- `python3 scripts/fetch_words.py` downloads the other languages' word lists into `data/`.
- `python3 scripts/build_words.py` regenerates `Words.js` and `lang/<code>_words.js` from `data/`.
- `python3 scripts/build_emoji_names.py` regenerates `EmojiNames.js` and `lang/<code>_emoji.js` from Unicode CLDR.
- `tests/test_predict.qml` checks suggestions and autocorrect against common typos.
- `tests/test_swipe.qml` checks the swipe decoder with drawn, wobbly paths.
- `tests/test_emoji.qml` checks emoji search results.
- `tests/test_languages.qml` checks every language's keys, suggestions, swipe and emoji search.
- `tests/test_plugin.qml` drives `plugin/theone.qml` against a fake Maliit server:

```bash
ssh sfbuild 'cd ~/src/theone/tests && QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software qmlscene -I fake -I ../qml test_plugin.qml'
ssh sfbuild 'cd ~/src/theone/tests && QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software qmlscene test_predict.qml'
ssh sfbuild 'cd ~/src/theone/tests && QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software qmlscene test_swipe.qml'
ssh sfbuild 'cd ~/src/theone/tests && QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software qmlscene test_emoji.qml'
ssh sfbuild 'cd ~/src/theone/tests && QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software qmlscene test_languages.qml'
```

## Layout

| Path | What |
|---|---|
| `plugin/theone.qml` | Maliit entry point, installed to `/usr/lib64/maliit/plugins/` |
| `qml/org/theone/keyboard/` | The keyboard module, installed to `/usr/share/maliit/plugins/` |
| `qml/org/theone/keyboard/Predict.js` | Suggestions, autocorrect and learning |
| `qml/org/theone/keyboard/Swipe.js` | Swipe typing: matches the drawn path to words |
| `qml/org/theone/keyboard/Languages.js` | The languages: names, letter rows, accents |
| `qml/org/theone/keyboard/Words.js` | Generated English word list (do not edit) |
| `qml/org/theone/keyboard/lang/` | Generated word lists and emoji names of the other languages (do not edit) |
| `qml/org/theone/keyboard/EmojiNames.js` | Generated emoji names and keywords for search (do not edit) |
| `scripts/theone-keyboard` | On/off switch (edits `~/.config/maliit.org/server.conf`) |
| `rpm/theone-keyboard.spec` | Package spec |

## Licence

theOne's code is under the MIT License (`LICENSE`). The bundled parts keep their own licences:

Inter font: SIL Open Font License 1.1 (`qml/org/theone/keyboard/fonts/Inter-LICENSE.txt`).

Word lists: [FrequencyWords](https://github.com/hermitdave/FrequencyWords) by
Hermit Dave, built from OpenSubtitles 2018, licensed CC BY-SA 4.0. Which words take a
capital and which unaccented spellings are
typos comes from [Wiktionary](https://www.wiktionary.org/) page titles and categories,
also CC BY-SA 4.0 (`data/<code>_cased.txt`, `data/<code>_typos.txt`). English misspellings
(`data/en_typos.txt`) start from Wikipedia's
[Lists of common misspellings/For machines](https://en.wikipedia.org/wiki/Wikipedia:Lists_of_common_misspellings/For_machines),
CC BY-SA 4.0. Ukrainian words and capitals are checked against the
[Leipzig Corpora](https://wortschatz.uni-leipzig.de/en/download/) (via HeliBoard), CC BY 4.0.
Details in `data/README.md`. `Words.js` and
`lang/<code>_words.js` are derived from these and carry the same licence.

Emoji pictures: [Noto Emoji](https://github.com/googlefonts/noto-emoji) 3D set by Google,
downloaded with `scripts/fetch_emoji.py` into `qml/org/theone/keyboard/emoji/` (licence in
`emoji/LICENSE`). Qt 5.6 on Sailfish can't draw colour emoji fonts, so the emoji page shows
these pictures; the emoji you type are still normal text, drawn by the app.

Emoji search words: emoji names and keywords in each language from
[Unicode CLDR](https://github.com/unicode-org/cldr) (release 49), Unicode License v3.
`scripts/build_emoji_names.py` writes them to `EmojiNames.js` and `lang/<code>_emoji.js`,
with the licence at the top.

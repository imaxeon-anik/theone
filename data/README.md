# Word list data

`<code>_50k.txt` are the 50k frequency lists from
[hermitdave/FrequencyWords](https://github.com/hermitdave/FrequencyWords)
(`content/2018/<lang>/<lang>_50k.txt`, built from OpenSubtitles 2018), by Hermit Dave,
for English and theOne's other languages (Portuguese is `pt_br`, Norwegian `no`).
Licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).

`<code>_cased.txt` lists the words of each list that are written with a capital
(German nouns, names), and `<code>_typos.txt` the unaccented spellings that are typos
of an accented word ("nao" for "não"). Both come from
[Wiktionary](https://www.wiktionary.org/) page titles and categories, also
CC BY-SA 4.0. `scripts/fetch_words.py` downloads and derives these files.

`scripts/build_words.py` turns them into `qml/org/theone/keyboard/Words.js` (English:
rejoined contractions, fragments removed, `blocklist.txt` words kept out of
suggestions) and `qml/org/theone/keyboard/lang/<code>_words.js`. The generated lists
are adaptations and are shared under the same licence.

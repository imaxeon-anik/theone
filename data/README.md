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

`en_typos.txt` is the English one. The subtitle counts include real misspellings
("helo", "adress"), and a word in the list is never autocorrected, so these are
left out. It starts from Wikipedia's
[Lists of common misspellings/For machines](https://en.wikipedia.org/wiki/Wikipedia:Lists_of_common_misspellings/For_machines),
CC BY-SA 4.0. A spelling is kept in the word list when it is a real word, or when
the correction this keyboard would pick is the wrong word ("wich" would become
"with"). "helo" and "wat" are subtitle typos that page does not list.

`scripts/build_words.py` turns them into `qml/org/theone/keyboard/Words.js` (English:
rejoined contractions, fragments removed, `blocklist.txt` words kept out of
suggestions) and `qml/org/theone/keyboard/lang/<code>_words.js`. The generated lists
are adaptations and are shared under the same licence.

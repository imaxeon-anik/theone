#!/usr/bin/env python3
"""Download the word lists for theOne's extra languages into data/.

For each language (scripts/languages.py):
  data/<code>_50k.txt     the 50k frequency list from hermitdave/FrequencyWords
                          (OpenSubtitles 2018, CC BY-SA 4.0), as published.
  data/<code>_cased.txt   the words of that list that are written with a capital
                          (German nouns, names): those whose Wiktionary page title
                          only exists capitalised. German words with both pages
                          ("haus" is also a form of "hausen") are settled by the
                          pages' categories: see german_both(). Outside German, English Wiktionary
                          (which covers every language) must not have the lower-case
                          word either, as the smaller editions miss many pages.
                          Wiktionary is CC BY-SA 4.0 too.

  data/<code>_typos.txt   unaccented spellings in that list that are typos of an
                          accented word ("nao" for "não", "pa" for "på"): the accented
                          word is far more common, and the plain one is no Wiktionary
                          page or rarer still. build_words.py leaves them out, so
                          autocorrect puts the accent in.

The frequency lists are all lower case, so without the second file German
suggestions would read "haus" instead of "Haus".

    python3 scripts/fetch_words.py [code ...]
"""
import gzip
import io
import json
import os
import sys
import subprocess
import time
import unicodedata

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from languages import LANGS  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")
FW = "https://raw.githubusercontent.com/hermitdave/FrequencyWords/master/content/2018/%s/%s_50k.txt"
WIKT = "https://dumps.wikimedia.org/%swiktionary/latest/%swiktionary-latest-all-titles-in-ns0.gz"

def fetch(url):
    # curl rather than urllib: it uses the system's certificate store.
    for attempt in range(5):
        r = subprocess.run(["curl", "-sfL", "--noproxy", "*", "-A", "theone-keyboard-build/1.0", url],
                           capture_output=True)
        if r.returncode == 0:
            return r.stdout
        time.sleep(10 * (attempt + 1))   # the dump server limits parallel downloads
    raise SystemExit("could not download " + url)


def titles_of(edition):
    titles = set()
    with gzip.open(io.BytesIO(fetch(WIKT % (edition, edition))), "rt", encoding="utf-8") as f:
        for line in f:
            titles.add(line.rstrip("\n"))
    return titles


def fold(w):
    w = unicodedata.normalize("NFD", w)
    w = "".join(c for c in w if unicodedata.category(c) != "Mn")
    return w.replace("ß", "ss").replace("ø", "o").replace("æ", "ae").replace("œ", "oe")


def typos(counts, titles, lang):
    """Unaccented words that are typos of a far more common accented one."""
    accented = {}      # plain spelling -> (count, word) of its most common accented form
    for w, c in counts.items():
        f = fold(w)
        if f != w and c > accented.get(f, (0, ""))[0]:
            accented[f] = (c, w)
    ratio = lang.get("typo_ratio", 20)
    out = []
    for w, c in sorted(counts.items(), key=lambda kv: -kv[1]):
        if w not in accented or fold(w) != w:
            continue
        ac, aw = accented[w]
        r = ac / c
        if lang.get("final_accent") and len(w) >= 3 and aw[:-1] == w[:-1] and r >= 0.5:
            out.append(w)          # perche -> perché, citta -> città
        elif r >= ratio or (r >= 5 and w not in titles):
            out.append(w)
    return out


API = "https://%s.wiktionary.org/w/api.php?action=query&format=json&prop=categories&cllimit=max&titles=%s"
# Only the categories german_both() looks at, so each request answers a whole batch.
WANTED = ["Deutsch", "Grundformeintrag (Deutsch)", "Substantiv (Deutsch)", "Deklinierte Form (Deutsch)",
          "Vorname (Deutsch)", "Nachname (Deutsch)", "Toponym (Deutsch)"]


def categories(edition, titles):
    """title -> set of category names (without "Kategorie:"), 50 titles per request.
    Answers are kept in a cache file next to this script's output, so a stopped run
    picks up where it left off."""
    from urllib.parse import quote
    cache_path = os.path.join(DATA, ".categories-%s.json" % edition)
    out = {}
    if os.path.exists(cache_path):
        out = {k: set(v) for k, v in json.load(open(cache_path, encoding="utf-8")).items()}
    todo = [t for t in titles if t not in out]
    for i in range(0, len(todo), 50):
        batch = todo[i:i + 50]
        found = {t: set() for t in batch}
        cont = ""
        for _ in range(20):
            wanted = "&clcategories=" + quote("|".join("Kategorie:" + c for c in WANTED))
            d = json.loads(fetch(API % (edition, quote("|".join(batch))) + wanted + cont))
            norm = {n["to"]: n["from"] for n in d.get("query", {}).get("normalized", [])}
            for page in d.get("query", {}).get("pages", {}).values():
                cats = found.setdefault(norm.get(page["title"], page["title"]), set())
                for c in page.get("categories", []):
                    cats.add(c["title"].split(":", 1)[1])
            if "continue" not in d or "clcontinue" not in d["continue"]:
                break
            cont = "&clcontinue=" + quote(d["continue"]["clcontinue"])
        out.update(found)
        with open(cache_path, "w", encoding="utf-8") as f:
            json.dump({k: sorted(v) for k, v in out.items()}, f)
        print("  categories: %d of %d" % (min(i + 50, len(todo)), len(todo)), flush=True)
        time.sleep(0.3)
    return out


# Forms of sein, haben, werden and the modal verbs: no "-en" rule finds their verb.
IRREGULAR = set("ist sind bin bist seid war waren warst wart hast hat habe hab hatte hatten hattest "
                "wird werde wirst werdet würde würden muss musst will willst soll sollst kann kannst "
                "darf mag weiß tut".split())
# Checked by hand in the top 8000: verb forms and English words that the rule below
# would otherwise capitalise.
KEEP_LOWER = set("kamen kümmert schrieb nahmen holst warf schlief fuhren tritt jünger like out "
                 "miss deal ex".split())


def german_both(words, titles):
    """German words whose page exists in both cases ("haus" is also a form of the rare
    verb "hausen"). Capitalise when the lower-case page is not German, or when the
    capitalised page is a German noun lemma, the lower-case word is not an adjective
    form or a form of a common verb ("liebe", "sage", "gute", "ist" stay), and it is
    among the 8000 most common words (the ones checked by hand). A lower-case lemma
    ("essen", "leben") always stays."""
    rank = {w: i for i, w in enumerate(words)}
    both = [w for w in words if len(w) > 1 and w.isalpha() and w in titles and w[:1].upper() + w[1:] in titles]
    cats = categories("de", both + [w[:1].upper() + w[1:] for w in both])
    out = set()
    for w in both:
        cap = w[:1].upper() + w[1:]
        capc, low = cats.get(cap, set()), cats.get(w, set())
        if "Deutsch" not in capc or w in KEEP_LOWER:
            continue
        if "Deutsch" not in low:
            if any(c in WANTED[2:] for c in capc):
                out.add(w)
            continue
        if ("Grundformeintrag (Deutsch)" in low or "Deklinierte Form (Deutsch)" in low
                or w in IRREGULAR or rank[w] >= 8000):
            continue
        if not ("Substantiv (Deutsch)" in capc and "Grundformeintrag (Deutsch)" in capc):
            continue
        bases = [w + "en", w + "n"] + ([w[:-1] + "en"] if w.endswith("e") else [])
        if not any(rank.get(b, 1e9) < 10000 for b in bases):
            out.add(w)
    return out


english = None
codes = [c for c in (sys.argv[1:] or [c for c in LANGS if c != "en"]) if LANGS[c].get("fetch", True)]
for code in codes:
    lang = LANGS[code]
    raw = fetch(FW % (lang["fw"], lang["fw"]))
    path = os.path.join(DATA, code + "_50k.txt")
    with open(path, "wb") as f:
        f.write(raw)
    words = [line.split()[0] for line in raw.decode("utf-8").splitlines() if line.strip()]

    titles = titles_of(lang["wikt"])
    if not lang.get("nouns") and english is None:
        english = titles_of("en")
    cased = []
    both = german_both(words, titles) if lang.get("nouns") else set()
    for w in words:
        if w in both:
            cased.append(w[:1].upper() + w[1:])
            continue
        cap = w[:1].upper() + w[1:]
        if len(w) < 2 or not w.isalpha() or cap == w or w in titles or cap not in titles:
            continue
        if not lang.get("nouns") and w in english:
            continue
        cased.append(cap)
    with open(os.path.join(DATA, code + "_cased.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(cased) + "\n")
    counts = {}
    for line in raw.decode("utf-8").splitlines():
        parts = line.split()
        if len(parts) == 2:
            counts[parts[0]] = int(parts[1])
    bad = typos(counts, titles, lang) if lang.get("typos", True) else []
    with open(os.path.join(DATA, code + "_typos.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(bad) + "\n")
    print("%s: %d words, %d written with a capital, %d typos" % (code, len(words), len(cased), len(bad)))
    time.sleep(3)

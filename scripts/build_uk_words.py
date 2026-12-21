#!/usr/bin/env python3
"""Make the Ukrainian word data: data/uk_50k.txt, uk_cased.txt and uk_typos.txt.

The counts are the Ukrainian 50k list from hermitdave/FrequencyWords (OpenSubtitles
2018, CC BY-SA 4.0), as for the other languages. Those subtitles also hold Russian
lines ("что", "как") and split words at the apostrophe ("пам'ять" -> "пам" + "ять"),
so a word is kept only when it is in a list of real Ukrainian words: HeliBoard's
main_uk__experimental.combined, built from the Leipzig Corpora (CC BY 4.0). Codeberg
refuses scripted downloads: save it by hand from
https://codeberg.org/Helium314/aosp-dictionaries/src/branch/main/wordlists
That list also gives the capitals ("Київ") and the apostrophe words, whose count is
put back together from the two halves. Russian forms that list still has ("мне", "потом")
are left out by data/uk_russian.txt, checked by hand: a word that is also Ukrainian stays.

    python3 scripts/build_uk_words.py path/to/main_uk__experimental.combined
"""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")
FW = "https://raw.githubusercontent.com/hermitdave/FrequencyWords/master/content/2018/uk/uk_50k.txt"

if len(sys.argv) != 2:
    raise SystemExit(__doc__)

lower, capped = set(), {}
for line in open(sys.argv[1], encoding="utf-8"):
    if line.startswith(" word="):
        w = line[6:].split(",", 1)[0]
        if w == w.lower():
            lower.add(w)
        else:
            capped.setdefault(w.lower(), w)

raw = subprocess.run(["curl", "-sfL", FW], capture_output=True, check=True).stdout.decode("utf-8")
counts = {}
for line in raw.splitlines():
    parts = line.split()
    if len(parts) == 2:
        counts[parts[0]] = int(parts[1])

known = lower | set(capped)
russian = set(open(os.path.join(DATA, "uk_russian.txt"), encoding="utf-8").read().split())
out = {w: c for w, c in counts.items() if w in known and w not in russian}
# "пам'ять": the halves' smaller count. When a half is a word of its own ("з'їсти":
# "їсти"), its count is mostly that word's, so only a tenth goes to the joined word.
for w in lower:
    if w.count("'") != 1 or w in out:
        continue
    a, b = w.split("'")
    if a in counts and b in counts:
        c = min(counts[a], counts[b])
        out[w] = c if a not in known and b not in known else c // 10
out = {w: c for w, c in out.items() if c > 0}

ranked = sorted(out.items(), key=lambda kv: (-kv[1], kv[0]))
with open(os.path.join(DATA, "uk_50k.txt"), "w", encoding="utf-8") as f:
    f.write("".join("%s %d\n" % (w, c) for w, c in ranked))
cased = [capped[w] for w, c in ranked if w in capped and w not in lower]
with open(os.path.join(DATA, "uk_cased.txt"), "w", encoding="utf-8") as f:
    f.write("\n".join(cased) + "\n")
with open(os.path.join(DATA, "uk_typos.txt"), "w", encoding="utf-8") as f:
    f.write("\n")
print("uk: %d of %d subtitle words kept, %d with an apostrophe, %d written with a capital"
      % (len(ranked), len(counts), sum("'" in w for w in out), len(cased)))

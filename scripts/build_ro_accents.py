#!/usr/bin/env python3
"""Builds Resources/ro_accents.txt: which Romanian spelling is meant by plain letters.

Many Romanian words differ only in their diacritics or hyphen, and both spellings are valid: "sa" is
"să", "sa" or "s-a", "casa" is "casa" or "casă". This counts, in openly licensed text, how often each
spelling is used and which word comes before it. AccentContext.swift reads the table.

Text (only counts are kept, no sentences):
  - Mozilla Common Voice sentence collector, server/data/ro/sentence-collector.txt (CC0 1.0)
  - Amazon MASSIVE 1.1, data/ro-RO.jsonl (CC BY 4.0)
  - RONEC 2.0, data/{train,valid,test}.json (MIT)
  - RoDraCor, tei/*.xml (CC0 1.0), brought to today's spelling
Word list and frequencies: the same files as scripts/build_ro_dict.py.

Usage: build_ro_accents.py --hunspell DIR --wordfreq WHEEL --common-voice FILE --massive FILE
                           --ronec DIR --rodracor DIR --out Resources/ro_accents.txt
"""
import argparse
import glob
import json
import math
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_ro_dict as rodict  # noqa: E402

PLAIN = str.maketrans("ăâîșț", "aaist", "-")
WORD = r"[a-zăâîșț]+(?:-[a-zăâîșț]+)*"
TOKEN = re.compile(WORD + r"|[0-9]+|[.!?;:,]")

WEB_WEIGHT = 0.3        # weight of the web frequencies against the counted text
UNTYPED_ACCENTS = 0.15  # share of web text written without diacritics, taken off the plain spelling
PRIOR_WEIGHT = 2        # how many sightings after the same word the overall share counts for (Swift: same)


def tokens(text):
    out = [t for t in TOKEN.findall(text.translate(rodict.MODERN).lower())]
    return ["#" if t.isdigit() else t for t in out]


def texts(args):
    yield Path(args.common_voice).read_text(encoding="utf-8").splitlines()
    with open(args.massive, encoding="utf-8") as f:
        yield [json.loads(line)["utt"] for line in f]
    ronec = []
    for part in ("train", "valid", "test"):
        for d in json.loads((Path(args.ronec) / "data" / f"{part}.json").read_text(encoding="utf-8")):
            ronec.append("".join(t + (" " if s else "") for t, s in zip(d["tokens"], d["space_after"])))
    yield ronec
    drama = []
    for path in sorted(glob.glob(str(Path(args.rodracor) / "tei" / "*.xml"))):
        for p in re.findall(r"<p>(.*?)</p>", Path(path).read_text(encoding="utf-8"), re.S):
            p = re.sub(r"<.*?>", "", p).replace("sînt", "sunt")
            drama.append(re.sub(r"(?<=[a-zăâîșț])î(?=[a-zăâîșț])", "â", p))
    yield drama


class Model:
    def __init__(self, words, freq, text_sources):
        self.freq = freq
        self.valid = {w.lower() for w in words} | set(rodict.COMMON_HYPHENATED)
        self.spellings = defaultdict(set)
        for w in self.valid:
            self.spellings[w.translate(PLAIN)].add(w)
        self.count, self.after = Counter(), Counter()
        for lines in text_sources:
            for line in lines:
                self.add(tokens(line))
        for w, n in self.count.items():
            if "-" in w and n >= 2:
                self.spellings[w.translate(PLAIN)].add(w)
        self.total = sum(self.count.values())
        self.shares = {}
        self.shift = self.ending_shift()

    def add(self, line):
        # Text typed without diacritics would teach the wrong spelling.
        if "in" in line or any(t.isascii() and t.isalpha() and t not in self.valid and t in self.spellings
                               for t in line):
            return
        before = "."
        for t in line:
            if t[0].isalpha():
                self.count[t] += 1
                self.after[before, t] += 1
            before = t

    def web(self, w):
        return 10 ** (-self.freq[w] / 100) if w in self.freq else 0.0

    def share(self, plain):
        """Share of each spelling of `plain`, whatever comes before."""
        if plain not in self.shares:
            options = self.spellings[plain]
            accented = sum(self.web(w) for w in options if w != plain and "-" not in w)
            weights = {}
            for w in sorted(options):
                f = self.web(w)
                if w == plain:
                    f = max(f - UNTYPED_ACCENTS * accented, f * 0.1)
                elif "-" in w:
                    f = 10 ** (-rodict.COMMON_HYPHENATED.get(w, 900) / 100)
                weights[w] = f * self.total * WEB_WEIGHT + self.count[w] + 0.02
            total = sum(weights.values())
            self.shares[plain] = {w: x / total for w, x in weights.items()}
        return self.shares[plain]

    def ending_shift(self):
        """How much a word before favours "-ă" over "-a" (log odds): "o casă", "pe masă", "toată casa"."""
        seen, accented, expected = Counter(), Counter(), defaultdict(float)
        for (before, w), n in self.after.items():
            plain = w.translate(PLAIN)
            other = plain[:-1] + "ă"
            if "-" in w or not plain.endswith("a") or w not in (plain, other) \
                    or plain not in self.valid or other not in self.valid:
                continue
            share = self.share(plain)
            seen[before] += n
            accented[before] += n * (w == other)
            expected[before] += n * share[other] / (share[other] + share[plain])
        out = {}
        for before, n in seen.items():
            if n < 5:
                continue
            e, k = expected[before], accented[before]
            observed = math.log((k + 2 * e / n + 0.5) / (n - k + 2 * (1 - e / n) + 0.5))
            out[before] = observed - math.log((e + 0.5) / (n - e + 0.5))
        return out

    def lines(self):
        after = defaultdict(lambda: defaultdict(dict))
        for (before, w), n in self.after.items():
            if w in self.spellings[w.translate(PLAIN)]:
                after[w.translate(PLAIN)][before][w] = n
        yield "# Generated by scripts/build_ro_accents.py. Sources and licences: see there and guide/CREDITS.md."
        yield "# >word<TAB>shift towards -ă | plain<TAB>spelling=share,…<TAB>word before:count,…;…"
        for before in sorted(self.shift):
            if abs(self.shift[before]) >= 0.1:
                yield f">{before}\t{self.shift[before]:.2f}"
        for plain in sorted(self.spellings):
            options = self.spellings[plain]
            if options == {plain} or not any(w in self.count or w in self.freq or w in rodict.COMMON_HYPHENATED
                                             for w in options):
                continue
            if len(options) == 1 and "-" not in next(iter(options)):
                continue  # one valid spelling: ordinary autocorrect adds the accents
            share = {w: s for w, s in self.share(plain).items() if s >= 0.0005}
            order = sorted(share, key=lambda w: (-share[w], w))
            seen = []
            for before in sorted(after[plain]):
                counts = [after[plain][before].get(w, 0) for w in order]
                if any(counts):
                    seen.append(before + ":" + ",".join(map(str, counts)))
            if len(order) == 1:
                seen = []
            yield "\t".join([plain, ",".join(f"{w}={share[w]:.4g}" for w in order), ";".join(seen)])


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name in ("hunspell", "wordfreq", "common-voice", "massive", "ronec", "rodracor", "out"):
        ap.add_argument("--" + name, required=True)
    args = ap.parse_args()
    words = rodict.read_hunspell(args.hunspell)
    model = Model(words, rodict.frequencies(args.wordfreq), texts(args))
    lines = list(model.lines())
    Path(args.out).write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"{len(lines)} lines, {model.total} words counted", file=sys.stderr)


if __name__ == "__main__":
    main()

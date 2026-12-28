#!/usr/bin/env python3
"""Builds the Romanian dictionary (models/ro_kibodo.dict) from openly licensed data.

Words come from the Rospell Hunspell dictionary (GPL 2.0 / LGPL 2.1 / MPL 1.1; used under the
MPL 1.1), frequencies from wordfreq (code Apache 2.0, data CC BY-SA 4.0). Web text is full of Romanian typed without
diacritics ("si", "maine"), so a frequent word that is missing from Rospell is kept only when it
isn't the plain spelling of an accented word: otherwise "maine" would count as correct and never
become "mâine".

The output is an AOSP LatinIME version 202 binary dictionary, the format of the bundled ones.

    python3 -m pip install msgpack
    python3 scripts/build_ro_dict.py --out models/ro_kibodo.dict      # downloads its inputs
"""
import argparse, gzip, hashlib, itertools, os, re, struct, sys, tarfile, urllib.request, zipfile
from collections import defaultdict

HUNSPELL = ("https://registry.npmjs.org/dictionary-ro/-/dictionary-ro-3.0.0.tgz",
            "8ba62190dd452deecb25357873d4c69d17731a6bd17adfe8577023c2029047e0")
WORDFREQ = ("https://files.pythonhosted.org/packages/24/61/62835c475d69872d30689f284497853fe33fe1d6dd18f57346d13305861d/"
            "wordfreq-3.1.1-py3-none-any.whl", "4b1c6ecffc6198be3396d5cf871c4423ca71c907c231348d352dd54d62b97473")
ACCENTS = {"ă": "a", "â": "a", "î": "i", "ș": "s", "ț": "t"}
PLAIN = str.maketrans(ACCENTS)
MODERN = str.maketrans("şţŞŢ", "șțȘȚ")
LETTERS = re.compile(r"[a-zăâîșț]+(?:-[a-zăâîșț]+)*$", re.I)


def fetch(source, cache):
    url, sha256 = source
    os.makedirs(cache, exist_ok=True)
    path = os.path.join(cache, url.rsplit("/", 1)[1])
    if not os.path.exists(path):
        with urllib.request.urlopen(url) as r:
            data = r.read()
        if hashlib.sha256(data).hexdigest() != sha256:
            sys.exit(f"{url}: unexpected content")
        with open(path, "wb") as f:
            f.write(data)
    return path


# ---- Hunspell ---------------------------------------------------------------------------------

def read_affixes(text):
    """flag -> (kind, cross product, [(strip, add, condition)])"""
    out = {}
    for line in text.splitlines():
        p = line.split()
        if len(p) < 4 or p[0] not in ("PFX", "SFX"):
            continue
        kind, flag = p[0], p[1]
        if flag not in out:
            out[flag] = (kind, p[2] == "Y", [])
            continue
        strip = "" if p[2] == "0" else p[2]
        add = p[3].split("/")[0]
        add = "" if add == "0" else add
        cond = p[4] if len(p) > 4 and not p[4].startswith("#") else "."
        rx = re.compile((cond + "$") if kind == "SFX" else ("^" + cond))
        out[flag][2].append((strip, add, rx))
    return out


def apply(word, kind, rules):
    for strip, add, rx in rules:
        if not rx.search(word):
            continue
        if kind == "SFX" and word.endswith(strip):
            yield (word[: len(word) - len(strip)] if strip else word) + add
        elif kind == "PFX" and word.startswith(strip):
            yield add + word[len(strip):]


def expand(aff_text, dic_text):
    aff = read_affixes(aff_text)
    words = set()
    for line in dic_text.splitlines()[1:]:
        entry = line.split("\t")[0].strip()
        if not entry:
            continue
        stem, _, flags = entry.partition("/")
        words.add(stem)
        suffixed = []
        for f in flags:
            if f in aff and aff[f][0] == "SFX":
                forms = list(apply(stem, "SFX", aff[f][2]))
                words.update(forms)
                if aff[f][1]:
                    suffixed += forms
        for f in flags:
            if f in aff and aff[f][0] == "PFX":
                words.update(apply(stem, "PFX", aff[f][2]))
                if aff[f][1]:
                    for s in suffixed:
                        words.update(apply(s, "PFX", aff[f][2]))
    return {w.translate(MODERN) for w in words}


def read_hunspell(path):
    with tarfile.open(path) as t:
        aff, dic = (t.extractfile("package/" + n).read().decode("utf-8") for n in ("index.aff", "index.dic"))
    return expand(aff, dic)


# ---- Frequencies ------------------------------------------------------------------------------

def frequencies(wheel):
    import msgpack
    with zipfile.ZipFile(wheel) as z:
        bins = msgpack.unpackb(gzip.decompress(z.read("wordfreq/data/small_ro.msgpack.gz")), raw=False)
    out = {}
    for centibels, words in enumerate(bins[1:]):
        for w in words:
            out.setdefault(w.translate(MODERN), centibels)
    return out


# Everyday hyphenated forms, in centibels like wordfreq's (it splits at hyphens, so it has no
# numbers of its own for them). Estimated from the frequency of their parts.
COMMON_HYPHENATED = {
    "s-a": 235, "într-o": 255, "într-un": 260, "dintr-o": 300, "dintr-un": 300, "printr-o": 330, "printr-un": 330,
    "n-am": 285, "n-ai": 300, "n-are": 295, "n-a": 280, "n-au": 310, "n-ar": 320, "n-aș": 335, "n-avem": 335,
    "mi-a": 285, "mi-am": 300, "mi-e": 310, "mi-ar": 340, "mi-ai": 325, "mi-au": 340, "ți-am": 315, "ți-a": 310, "ți-e": 330,
    "ți-ar": 350, "ți-ai": 335, "i-a": 280, "i-am": 295, "i-au": 320, "i-ar": 345, "l-a": 285, "l-am": 295, "l-au": 315,
    "l-ai": 340, "le-a": 310, "le-am": 325, "le-au": 340, "ne-a": 325, "ne-am": 310, "ne-au": 345, "v-a": 340, "v-am": 335,
    "v-ați": 345, "m-am": 285, "m-a": 295, "m-ai": 325, "m-au": 345, "m-aș": 355, "te-ai": 320, "te-am": 310, "te-a": 340,
    "s-au": 275, "s-ar": 300, "s-o": 330, "s-ați": 430, "le-ar": 360, "ce-i": 340, "ce-ai": 340, "ce-am": 355, "ce-a": 355,
    "nu-i": 315, "nu-mi": 325, "nu-ți": 335, "nu-l": 345, "nu-și": 350, "să-mi": 325, "să-ți": 325, "să-i": 320, "să-l": 325,
    "să-și": 320, "să-ne": 420, "să-o": 450, "și-a": 310, "și-au": 330, "și-ar": 370, "și-am": 360, "de-a": 310, "de-ai": 380,
    "de-ale": 400, "am-o": 420, "într-adevăr": 335, "dă-mi": 370, "uită-te": 375, "du-te": 370, "lasă-mă": 385, "hai-hai": 500,
    "n-o": 345, "n-ați": 360, "c-am": 380, "c-a": 380, "c-o": 400, "într-ale": 430, "dintr-ale": 470, "l-ar": 360, "i-ai": 350,
}
UNRANKED = 720       # valid, but too rare for the frequency list
SHORT_SLANG = {"lol", "pls", "btw", "idk", "omg", "bro", "vip", "ceo", "sms", "gps", "usb", "pdf", "app", "pc", "tv", "hr", "ai"}
PROPER = 640         # capitalised words without a number of their own


def probability(cb):
    """AOSP probability (0..255): linear fit of the bundled it, es and fr dictionaries on wordfreq."""
    return max(1, min(250, round(A + B * cb)))


A, B = 244.5, -0.274


def build(words, freq):
    entries = {}
    lower = {w for w in words if w == w.lower()}
    accented_by_plain = defaultdict(set)
    for w in words:
        p = w.lower().translate(PLAIN)
        if p != w.lower():
            accented_by_plain[p].add(w.lower())
    for w in words:
        if not LETTERS.match(w) or len(w) > 40:
            continue
        cb = freq.get(w.lower())
        if "-" in w:
            cb = COMMON_HYPHENATED.get(w.lower(), UNRANKED - 60)
        elif w != w.lower():
            if w.lower() in lower:
                continue
            cb = PROPER if cb is None else cb
        elif cb is None and len(w) <= 3:
            continue                     # obscure short forms are nearly always typos
        entries[w] = probability(UNRANKED if cb is None else cb)
    for w, cb in COMMON_HYPHENATED.items():
        entries[w] = probability(cb)
    for w in SHORT_SLANG:
        entries.setdefault(w, probability(500))
    known = {w.lower() for w in entries}
    added = dropped = 0
    for w, cb in freq.items():
        if w in known or cb > 560 or len(w) < 4 or not re.match(r"[a-zăâîșț]+$", w):
            continue
        if w in accented_by_plain:       # "maine", "fara": the plain spelling of a real word
            dropped += 1
            continue
        entries[w] = probability(cb + 40)  # names, slang and loanwords, ranked a little lower
        added += 1
    print(f"{len(entries)} words, {added} from the frequency list only, "
          f"{dropped} plain spellings left out", file=sys.stderr)
    return entries


# ---- AOSP version 202 writer ---------------------------------------------------------------------

class Node:
    __slots__ = ("chars", "prob", "children", "pos", "addr_pos")

    def __init__(self, chars, prob, children):
        self.chars, self.prob, self.children = chars, prob, children


def make_array(items, depth):
    """items: sorted [(code points, prob)] sharing their first `depth` code points."""
    out = []
    for _, group in itertools.groupby(items, key=lambda it: it[0][depth]):
        group = list(group)
        first, last = group[0][0], group[-1][0]
        end = depth + 1
        while end < len(first) and end < len(last) and first[end] == last[end]:
            end += 1
        prob = None
        if len(first) == end:
            prob = group[0][1]
            group = group[1:]
        out.append(Node(first[depth:end], prob, make_array(group, end) if group else None))
    out.sort(key=lambda n: -(n.prob or 0))
    return out


def encode_chars(chars):
    b = b"".join(bytes([c]) if 0x20 <= c <= 0xFF else c.to_bytes(3, "big") for c in chars)
    return b + b"\x1f" if len(chars) > 1 else b


def write_dict(entries, path, attributes):
    items = sorted((tuple(map(ord, w)), p) for w, p in entries.items())
    root = make_array(items, 0)
    body = bytearray()

    def write_array(nodes):
        n = len(nodes)
        body.extend(bytes([n]) if n < 0x80 else struct.pack(">H", 0x8000 | n))
        for node in nodes:
            flags = (0x20 if len(node.chars) > 1 else 0) | (0x10 if node.prob is not None else 0) \
                | (0xC0 if node.children else 0)
            body.append(flags)
            body.extend(encode_chars(node.chars))
            if node.prob is not None:
                body.append(node.prob)
            if node.children:
                node.addr_pos = len(body)
                body.extend(b"\0\0\0")
        # Children follow in node order, so addresses only grow (the reader relies on it).
        for node in nodes:
            if node.children:
                offset = len(body) - node.addr_pos
                body[node.addr_pos:node.addr_pos + 3] = offset.to_bytes(3, "big")
                write_array(node.children)

    write_array(root)
    attrs = b"".join(k.encode() + b"\x1f" + v.encode() + b"\x1f" for k, v in attributes.items())
    header = struct.pack(">IHHI", 0x9BC13AFE, 202, 0, 12 + len(attrs)) + attrs
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    with open(path, "wb") as f:
        f.write(header + body)
    print(f"{path}: {len(header) + len(body)} bytes", file=sys.stderr)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", default="models/ro_kibodo.dict")
    ap.add_argument("--cache", default="build/ro-data")
    ap.add_argument("--hunspell", help="local dictionary-ro .tgz instead of the download")
    ap.add_argument("--wordfreq", help="local wordfreq wheel instead of the download")
    args = ap.parse_args()
    words = read_hunspell(args.hunspell or fetch(HUNSPELL, args.cache))
    print(f"{len(words)} words from Rospell", file=sys.stderr)
    entries = build(words, frequencies(args.wordfreq or fetch(WORDFREQ, args.cache)))
    write_dict(entries, args.out, {
        "dictionary": "main:ro", "locale": "ro", "version": "1",
        "description": "Romanian (Rospell + wordfreq)", "date": "1798416000"})


if __name__ == "__main__":
    main()

import Foundation

/// Picks the spelling meant by plain letters when several are valid words, from the word before:
/// Romanian "sa" is "să", "sa" or "s-a", and "casa" is "casă" after "o" but "casa" after "toată".
/// The counts come from `Resources/ro_accents.txt` (scripts/build_ro_accents.py).
public final class AccentContext {
    /// A spelling replaces a typed word that is valid itself only above this share.
    static let minimumShare = 0.65
    /// How many sightings after the same word the overall share counts for (same as in the script).
    private static let priorWeight = 2.0

    private struct Entry {
        var spellings: [(word: String, share: Double)]
        /// Word before -> sightings of each spelling, in the order of `spellings`.
        var after: [Substring: [Double]]
    }

    /// Kept as text and parsed when a word is looked up: the parsed table would take several MB.
    private let lines: [Substring: Substring]
    private let endingShift: [Substring: Double]

    public init(text: String) {
        var lines: [Substring: Substring] = [:]
        var shifts: [Substring: Double] = [:]
        for line in text.split(separator: "\n") where !line.hasPrefix("#") {
            guard let tab = line.firstIndex(of: "\t") else { continue }
            let key = line[..<tab], rest = line[line.index(after: tab)...]
            if key.hasPrefix(">") { shifts[key.dropFirst()] = Double(rest) } else { lines[key] = rest }
        }
        self.lines = lines
        endingShift = shifts
    }

    public convenience init?(url: URL) {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        self.init(text: text)
    }

    /// The spelling to use for `word`, or nil to leave it as typed. `isValid`: is it a dictionary word?
    func spelling(of word: String, context: String, isValid: (String) -> Bool) -> String? {
        let plain = word.lowercased()
        guard plain.allSatisfy({ $0.isASCII && $0.isLetter }) else { return nil }
        let before = Self.token(before: context)
        guard var entry = entry(for: plain, isValid: isValid) else { return nil }

        if plain.hasSuffix("a"), let shift = endingShift[Substring(before)],
           entry.spellings.contains(where: { $0.word == plain }),
           let accented = entry.spellings.firstIndex(where: { $0.word == plain.dropLast() + "ă" }) {
            entry.spellings[accented].share *= exp(shift)
            let total = entry.spellings.reduce(0) { $0 + $1.share }
            for i in entry.spellings.indices { entry.spellings[i].share /= total }
        }
        let counts = entry.after[Substring(before)] ?? []
        let seen = counts.reduce(0, +)
        var best: (word: String, share: Double)?
        for (i, s) in entry.spellings.enumerated() {
            let share = ((i < counts.count ? counts[i] : 0) + Self.priorWeight * s.share) / (seen + Self.priorWeight)
            if share > best?.share ?? 0 { best = (s.word, share) }
        }
        guard let best, best.word != plain, best.share >= Self.minimumShare || !isValid(plain) else { return nil }
        return best.word
    }

    /// `spelling(of:)` for a word that was guessed (corrected or swiped), whose accents are part of the guess.
    func spelling(ofGuess word: String, context: String, isValid: (String) -> Bool) -> String? {
        let plain = word.folding(options: .diacriticInsensitive, locale: nil).filter { $0 != "-" }
        let spelling = spelling(of: plain, context: context, isValid: isValid)
        return spelling == word.lowercased() ? nil : spelling
    }

    private func entry(for plain: String, isValid: (String) -> Bool) -> Entry? {
        guard let line = lines[Substring(plain)] else {
            // Too rare to have been counted: the word before may still tell "-ă" from "-a".
            let accented = plain.dropLast() + "ă"
            guard plain.count > 2, plain.hasSuffix("a"), isValid(plain), isValid(String(accented)) else { return nil }
            return Entry(spellings: [(plain, 0.5), (String(accented), 0.5)], after: [:])
        }
        let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
        let spellings = fields[0].split(separator: ",").compactMap { s -> (word: String, share: Double)? in
            let p = s.split(separator: "=")
            guard p.count == 2, let share = Double(p[1]) else { return nil }
            return (String(p[0]), share)
        }
        var after: [Substring: [Double]] = [:]
        if fields.count > 1 {
            for s in fields[1].split(separator: ";") {
                guard let colon = s.lastIndex(of: ":"), colon > s.startIndex else { continue }
                after[s[..<colon]] = s[s.index(after: colon)...].split(separator: ",").map { Double($0) ?? 0 }
            }
        }
        return Entry(spellings: spellings, after: after)
    }

    /// The last word of `context` in lower case, a punctuation mark, "#" for a number, or "." at the
    /// start of a text or line.
    static func token(before context: String) -> String {
        let quotes: Set<Character> = ["\"", "„", "”", "“", "«", "»", "(", ")", "'", "’"]
        var rest = Substring(context)
        while let c = rest.last, !c.isNewline, c.isWhitespace || quotes.contains(c) { rest.removeLast() }
        guard let last = rest.last, !last.isNewline else { return "." }
        if ".!?;:,".contains(last) { return String(last) }
        if last == "…" { return "." }
        if last.isNumber { return "#" }
        let word = rest.reversed().prefix { $0.isLetter || $0 == "-" }
        return String(word.reversed()).lowercased()
    }
}

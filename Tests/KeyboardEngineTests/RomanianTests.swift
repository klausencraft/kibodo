import XCTest
@testable import KeyboardEngine

/// Romanian: plain letters become the spelling that is meant, with diacritics and hyphens.
final class RomanianTests: XCTestCase {
    private func type(_ text: String) -> String {
        let suggester = Suggester(primary: TestDicts.ro)
        suggester.accentContext = TestDicts.roAccents
        let logic = InputLogic(suggester: suggester)
        let placed = PlacedLayout.place(Layouts.letters(language: "ro", showGlobe: false), width: 402, rowHeight: 54)
        logic.keyboard = placed.makeGeometry(scale: 3)
        let doc = FakeDoc()
        for word in text.split(separator: " ") {
            for ch in word {
                let key = placed.keys.first { $0.spec.action == .character(ch.lowercased()) }!
                logic.onCharacter(String(ch), x: Int32(key.frame.midX * 3), y: Int32(key.frame.midY * 3), in: doc)
            }
            logic.onSpace(in: doc)
        }
        return doc.text.trimmingCharacters(in: .whitespaces)
    }

    func testDiacriticsOfUnambiguousWords() {
        XCTAssertEqual(type("maine si poimaine"), "mâine și poimâine")
        XCTAssertEqual(type("multumesc frumos"), "mulțumesc frumos")
    }

    func testSpellingFollowsTheWordBefore() {
        XCTAssertEqual(type("vreau sa vin"), "vreau să vin")
        XCTAssertEqual(type("am o casa"), "am o casă")
        XCTAssertEqual(type("toata casa"), "toată casa")
        XCTAssertEqual(type("sunt doua"), "sunt două")
        XCTAssertEqual(type("a doua zi"), "a doua zi")
    }

    func testHyphens() {
        XCTAssertEqual(type("nam timp"), "n-am timp")
        XCTAssertEqual(type("sunt intro casa"), "sunt într-o casă")
        XCTAssertEqual(type("ce tiam spus"), "ce ți-am spus")
    }

    func testTypoAndDiacritic() {
        XCTAssertEqual(type("multumwsc"), "mulțumesc")
    }

    func testCorrectWordsStay() {
        XCTAssertEqual(type("el vine sau pleaca"), "el vine sau pleacă")
        XCTAssertEqual(type("carte bun iau vin mare"), "carte bun iau vin mare")
    }

    func testTypedDiacriticsStay() {
        let accents = TestDicts.roAccents
        XCTAssertNil(accents.spelling(of: "să", context: "vreau ", isValid: { _ in true }))
    }

    func testWordBefore() {
        XCTAssertEqual(AccentContext.token(before: ""), ".")
        XCTAssertEqual(AccentContext.token(before: "Vreau "), "vreau")
        XCTAssertEqual(AccentContext.token(before: "da, "), ",")
        XCTAssertEqual(AccentContext.token(before: "am 3 "), "#")
        XCTAssertEqual(AccentContext.token(before: "într-o "), "într-o")
        XCTAssertEqual(AccentContext.token(before: "gata\n"), ".")
    }
}

/// "Mix languages": English words inside a Romanian sentence and the other way round.
final class MixedLanguageTests: XCTestCase {
    private func run(_ typed: String, on language: String, primary: LatinDictionary, other: LatinDictionary,
                     mix: Bool, context: String) -> SuggestedWords {
        let p = PlacedLayout.place(Layouts.letters(language: language, showGlobe: false), width: 402, rowHeight: 54)
        var c = WordComposer()
        for ch in typed {
            let key = p.keys.first { $0.spec.action == .character(String(ch)) }!
            c.add(codePoint: Int32(ch.unicodeScalars.first!.value), x: Int32(key.frame.midX * 3), y: Int32(key.frame.midY * 3))
        }
        let sug = Suggester(primary: primary)
        sug.secondary = [other]
        sug.mixLanguages = mix
        return sug.suggest(composer: c, prevWords: [PrevWord(context)], keyboard: p.makeGeometry(scale: 3),
                           autoCorrectEnabled: true, context: context + " ")
    }

    func testOtherLanguageTypoIsCorrected() {
        let en = run("tomorow", on: "ro", primary: TestDicts.ro, other: TestDicts.en, mix: true, context: "pe")
        XCTAssertEqual(en.autoCorrection, "tomorrow", "\(en)")
        let ro = run("multumwsc", on: "en", primary: TestDicts.en, other: TestDicts.ro, mix: true, context: "say")
        XCTAssertEqual(ro.autoCorrection, "mulțumesc", "\(ro)")
    }

    func testValidWordsOfEitherLanguageStay() {
        for (typed, context) in [("meeting", "un"), ("deadline", "avem")] {
            let r = run(typed, on: "ro", primary: TestDicts.ro, other: TestDicts.en, mix: true, context: context)
            XCTAssertNil(r.autoCorrection, "\(typed): \(r)")
        }
    }

    func testSwipeOtherLanguage() {
        let p = PlacedLayout.place(Layouts.letters(language: "ro", showGlobe: false), width: 402, rowHeight: 54)
        let sug = Suggester(primary: TestDicts.ro)
        sug.secondary = [TestDicts.en]
        sug.mixLanguages = true
        let g = GestureTests.path(for: "tomorrow", on: p, scale: 3)
        let words = sug.gestureSuggest(xs: g.xs, ys: g.ys, times: g.ts, prevWords: [PrevWord("pe")],
                                       keyboard: p.makeGeometry(scale: 3)!, context: "pe ")
        XCTAssertEqual(words.first, "tomorrow", "\(words)")
    }
}

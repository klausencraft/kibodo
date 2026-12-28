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

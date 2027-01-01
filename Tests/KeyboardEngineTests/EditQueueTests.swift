import XCTest
@testable import KeyboardEngine

final class EditQueueTests: XCTestCase {
    func testKeysWaitForTheSpeechBeforeThem() {
        let q = EditQueue()
        var text = ""
        q.run { text += "a" }
        let speech = q.reserve()
        q.run { text += "," }
        let more = q.reserve()
        q.run { text += "?" }
        XCTAssertEqual(text, "a")
        more { text += " two" }
        XCTAssertEqual(text, "a")
        speech { q.run { text += " one" } }
        XCTAssertEqual(text, "a one, two?")
    }

    func testClearDropsWaitingEdits() {
        let q = EditQueue()
        var text = ""
        let speech = q.reserve()
        q.run { text += "," }
        q.clear()
        speech { text += "late" }
        q.run { text += "b" }
        XCTAssertEqual(text, "b")
    }
}

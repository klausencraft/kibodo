import XCTest
@testable import KeyboardEngine

final class CursorLineTests: XCTestCase {
    func testMovesByOneWrappedLineInsideAParagraph() {
        let up = InputLogic.wrappedLineOffset(before: "abcdefghij123", after: "", up: true, width: 10)
        XCTAssertEqual(up, -10)
        let down = InputLogic.wrappedLineOffset(before: "abc", after: "defghij12345\nnext", up: false, width: 10)
        XCTAssertEqual(down, 10)
        // Shorter last line: stop at the paragraph's end.
        XCTAssertEqual(InputLogic.wrappedLineOffset(before: "abcdefgh", after: "ij1", up: false, width: 10), 3)
    }

    func testLeavesLineBreaksToTheCaller() {
        XCTAssertNil(InputLogic.wrappedLineOffset(before: "first paragraph\nabc", after: "", up: true, width: 10))
        XCTAssertNil(InputLogic.wrappedLineOffset(before: "abc", after: "def\nnext", up: false, width: 10))
    }

    func testLandsOnTheLastWrappedLineGoingUp() {
        XCTAssertEqual(InputLogic.lastLinePrefix(of: "abcdefghij12345", column: 3, width: 10), "abcdefghij123")
        XCTAssertEqual(InputLogic.lastLinePrefix(of: "abc", column: 8, width: 10), "abc")
        XCTAssertEqual(InputLogic.lastLinePrefix(of: "", column: 2, width: 10), "")
    }
}

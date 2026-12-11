import XCTest
@testable import DictCore

final class CommandTests: XCTestCase {
    func testLookup() {
        XCTAssertEqual(Command.parse("  ice cream \n"), .lookup("ice cream"))
        XCTAssertEqual(Command.parse("食べる"), .lookup("食べる"))
    }

    func testCommands() {
        XCTAssertEqual(Command.parse(":open"), .open(nil))
        XCTAssertEqual(Command.parse(":open ice cream"), .open("ice cream"))
        XCTAssertEqual(Command.parse(":history"), .history)
        XCTAssertEqual(Command.parse(":h"), .help)
        XCTAssertEqual(Command.parse(":q"), .quit)
        XCTAssertEqual(Command.parse("：quit"), .quit)
        XCTAssertEqual(Command.parse(""), .empty)
        XCTAssertEqual(Command.parse(":nope"), .unknown(":nope"))
    }
}

final class FormatterTests: XCTestCase {
    func testNumberedSensesAndExamples() {
        let out = DefinitionFormatter.format("happy a. 1 glad ▸ I am happy. 2 content 3 lucky")
        XCTAssertEqual(out, "happy a.\n  1 glad\n    ▸ I am happy.\n  2 content\n  3 lucky")
    }

    func testOrdinaryNumbersAreLeftAlone() {
        let text = "Founded in 1976, it has 1 office and 5 staff."
        XCTAssertEqual(DefinitionFormatter.format(text), text)
    }

    func testCircledNumbers() {
        XCTAssertEqual(DefinitionFormatter.format("名詞 ①利益②雨水"), "名詞\n  ① 利益\n  ② 雨水")
    }

    func testBulletInsideCitationIsKept() {
        XCTAssertEqual(DefinitionFormatter.format("〈宇津保物語•蔵開上〉"), "〈宇津保物語•蔵開上〉")
        XCTAssertEqual(DefinitionFormatter.format("noun • a note"), "noun\n    • a note")
    }

    func testOnlyWhitespaceChanges() {
        let raw = "run v. 1 move fast ▸ Run!奔跑 2 operate • note ①甲②乙"
        let strip = { (s: String) in s.filter { !$0.isWhitespace } }
        XCTAssertEqual(strip(DefinitionFormatter.format(raw)), strip(raw))
    }
}

final class WrapperTests: XCTestCase {
    private func columns(_ line: String) -> Int {
        line.reduce(0) { $0 + Wrapper.width(of: $1) }
    }

    func testWrapsAtWords() {
        let out = Wrapper.wrap(String(repeating: "word ", count: 20), columns: 22)
        for line in out.split(separator: "\n") {
            XCTAssertLessThanOrEqual(columns(line.trimmingCharacters(in: .whitespaces)), 22)
            XCTAssertTrue(line.split(separator: " ").allSatisfy { $0 == "word" })
        }
    }

    func testWideCharactersCountTwice() {
        let out = Wrapper.wrap(String(repeating: "字", count: 25), columns: 20)
        XCTAssertEqual(out.split(separator: "\n").map(\.count), [10, 10, 5])
    }

    func testKeepsIndent() {
        let out = Wrapper.wrap("    ▸ " + String(repeating: "word ", count: 10), columns: 24)
        XCTAssertTrue(out.split(separator: "\n").allSatisfy { $0.hasPrefix("    ") })
    }
}

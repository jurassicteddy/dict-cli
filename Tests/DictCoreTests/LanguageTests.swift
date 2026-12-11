import XCTest
@testable import DictCore

final class LanguageTests: XCTestCase {
    private func pair(_ from: String, _ to: String) -> LanguagePair {
        LanguagePair(from: from, to: to)
    }

    func testNormalize() {
        XCTAssertEqual(Language.normalize("en_US"), "en-us")
        XCTAssertEqual(Language.normalize("zh-TW"), "zh-hant-tw")
        XCTAssertEqual(Language.normalize("zh_HK"), "zh-hant-hk")
    }

    func testBroadCodeCoversVariants() {
        XCTAssertTrue(Language.matches("zh", "zh-hant-hk"))
        XCTAssertTrue(Language.matches("en", "en-us"))
        XCTAssertFalse(Language.matches("zh-hant-hk", "zh-hant"))
        XCTAssertFalse(Language.matches("en", "ja"))
        XCTAssertTrue(Language.matches("zh-hant-tw", "zh-hant"))
        XCTAssertFalse(Language.matches("zh-hant-tw", "zh-hant-hk"))
    }

    func testBilingualSelfPairIsCorrected() {
        let raw = [pair("zh-Hant", "zh-Hant"), pair("en", "zh-Hant")]
        XCTAssertEqual(Language.corrected(raw), [pair("zh-Hant", "en"), pair("en", "zh-Hant")])
    }

    func testMonolingualIsUntouched() {
        XCTAssertEqual(Language.corrected([pair("ja", "ja")]), [pair("ja", "ja")])
    }

    func testSelectionNeedsBothSidesInOnePair() {
        let pairs = [pair("ja", "en"), pair("en", "ja")]
        XCTAssertTrue(Selection(from: "en", to: "ja").includes(pairs))
        XCTAssertFalse(Selection(from: "en", to: "en").includes(pairs))
        XCTAssertTrue(Selection(to: "en").includes(pairs))
        XCTAssertTrue(Selection(from: "all", to: "all").includes([]))
    }
}

final class ArgumentTests: XCTestCase {
    func testDefaultsToAll() {
        XCTAssertEqual(Invocation.parse([]), .interactive(Selection()))
        XCTAssertEqual(Invocation.parse(["ice", "cream"]), .lookup("ice cream", Selection()))
    }

    func testLanguageOptions() {
        XCTAssertEqual(Invocation.parse(["--from", "en", "--to", "zh", "run"]),
                       .lookup("run", Selection(from: "en", to: "zh")))
        XCTAssertEqual(Invocation.parse(["--to", "ja"]), .interactive(Selection(to: "ja")))
    }

    func testVersion() {
        XCTAssertEqual(Invocation.parse(["--version"]), .version)
    }

    func testDoubleDash() {
        XCTAssertEqual(Invocation.parse(["--", "--to"]), .lookup("--to", Selection()))
    }

    func testBadInput() {
        for arguments in [["--from"], ["--to", "--langs"], ["--nope"], ["--"], [" "]] {
            guard case .invalid = Invocation.parse(arguments) else {
                return XCTFail("\(arguments) should be invalid")
            }
        }
    }

    func testLanguageCommands() {
        XCTAssertEqual(Command.parse(":from en"), .from("en"))
        XCTAssertEqual(Command.parse(":to"), .to(nil))
        XCTAssertEqual(Command.parse(":langs"), .languages)
    }
}

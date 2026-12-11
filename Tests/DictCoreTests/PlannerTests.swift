import XCTest
@testable import DictCore

final class PlannerTests: XCTestCase {
    private func pair(_ from: String, _ to: String) -> LanguagePair {
        LanguagePair(from: from, to: to)
    }

    private lazy var chinese = [pair("zh-Hant", "zh-Hant")]
    private lazy var chineseEnglish = [pair("zh-Hant", "en"), pair("en", "zh-Hant")]
    private lazy var japanese = [pair("ja", "ja")]
    private lazy var japaneseEnglish = [pair("ja", "en"), pair("en", "ja")]
    private lazy var all = chinese + chineseEnglish + japanese + japaneseEnglish
    private let setup = ["zh-hant", "en", "ja"]

    private func gaps(_ sources: [String], from: String? = nil, to: String? = nil,
                      answered: [LanguagePair] = [],
                      unknownPhrase: Bool = false) -> [LanguagePair] {
        Planner.gaps(sources: sources, from: from, to: to, setup: setup,
                     answered: answered, available: all, unknownPhrase: unknownPhrase)
    }

    func testSetupLanguagesMergeVariants() {
        XCTAssertEqual(Planner.setupLanguages([chinese, [pair("zh-Hant-HK", "zh-Hant-HK")],
                                               chineseEnglish, japanese]), setup)
    }

    func testSourceDetection() {
        XCTAssertEqual(Planner.sourceLanguages(of: "食べる", from: nil, hits: []), ["ja"])
        XCTAssertEqual(Planner.sourceLanguages(of: "happy", from: nil, hits: []), ["en"])
        XCTAssertEqual(Planner.sourceLanguages(of: "電腦", from: nil,
                                               hits: [chinese, chineseEnglish]), ["zh-hant"])
        XCTAssertEqual(Planner.sourceLanguages(of: "学校", from: nil,
                                               hits: [japanese, japaneseEnglish]), ["ja"])
        XCTAssertEqual(Planner.sourceLanguages(of: "勉強", from: nil, hits: [chinese, japanese]),
                       ["zh-hant", "ja"])
        XCTAssertEqual(Planner.sourceLanguages(of: "勉強", from: "ja", hits: [chinese]), ["ja"])
    }

    func testChineseInputIsMissingOnlyJapanese() {
        XCTAssertEqual(gaps(["zh-hant"], answered: chinese + chineseEnglish),
                       [pair("zh-hant", "ja")])
    }

    func testJapaneseInputIsMissingOnlyChinese() {
        XCTAssertEqual(gaps(["ja"], answered: japanese + japaneseEnglish),
                       [pair("ja", "zh-hant")])
    }

    func testEnglishInputNeedsNothing() {
        XCTAssertEqual(gaps(["en"]), [])
    }

    func testLanguageOutsideSetup() {
        XCTAssertEqual(gaps(["en"], to: "fr"), [pair("en", "fr")])
        XCTAssertEqual(gaps(["zh-hant"], to: "ko"), [pair("zh-hant", "ko")])
    }

    func testMisspelledEnglishIsNotTranslated() {
        XCTAssertEqual(gaps(["en"], to: "ja"), [])
    }

    func testPhraseDetection() {
        XCTAssertTrue(Planner.isPhrase("The weather is nice today"))
        XCTAssertTrue(Planner.isPhrase("I agree"))
        XCTAssertFalse(Planner.isPhrase("recieve"))
        XCTAssertFalse(Planner.isPhrase("  happy  "))
        XCTAssertFalse(Planner.isPhrase(""))
    }

    func testUnknownEnglishPhraseIsTranslated() {
        XCTAssertEqual(gaps(["en"], to: "ja", unknownPhrase: true), [pair("en", "ja")])
        XCTAssertEqual(gaps(["en"], from: "en", unknownPhrase: true),
                       [pair("en", "zh-hant"), pair("en", "ja")])
        XCTAssertEqual(gaps(["en"], unknownPhrase: true),
                       [pair("en", "zh-hant"), pair("en", "ja")])
        XCTAssertEqual(gaps(["en"], to: "en", unknownPhrase: true), [])
    }
}

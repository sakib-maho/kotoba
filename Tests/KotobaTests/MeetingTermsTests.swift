import XCTest
@testable import Kotoba

final class MeetingTermsTests: XCTestCase {
    func testRepeatedTermsAreKeptAndSingleOnesAreNot() {
        var v = MeetingTerms()
        for _ in 0..<3 { v.learn("開発部と試作部の連携について話します", language: "ja-JP") }
        v.learn("珍しい単語", language: "ja-JP")
        XCTAssertTrue(v.terms.contains("開発部") && v.terms.contains("試作部"))
        XCTAssertFalse(v.terms.contains("珍しい単語"))
    }

    func testOldTermsFade() {
        var v = MeetingTerms()
        for _ in 0..<2 { v.learn("Today Atlas review", language: "en-US") }
        for _ in 0..<6 { v.fade() }
        XCTAssertTrue(v.terms.isEmpty)
    }

    func testLimit() {
        var v = MeetingTerms()
        v.limit = 3
        for _ in 0..<2 { v.learn("alpha bravo charlie delta echo foxtrot", language: "en-US") }
        XCTAssertLessThanOrEqual(v.terms.count, 3)
    }
}

final class UnfinishedJapaneseTests: XCTestCase {
    func testParticleEndsWaitForTheVerb() {
        XCTAssertTrue(HeardText.looksUnfinished("各部署が", code: "ja-JP"))
        XCTAssertTrue(HeardText.looksUnfinished("開発部にお願いして、", code: "ja-JP"))
    }

    func testFinishedAndOtherLanguagesDoNotWait() {
        XCTAssertFalse(HeardText.looksUnfinished("開発部に依頼します", code: "ja-JP"))
        XCTAssertFalse(HeardText.looksUnfinished("それでいいですか", code: "ja-JP"))
        XCTAssertFalse(HeardText.looksUnfinished("the department,", code: "en-US"))
    }
}

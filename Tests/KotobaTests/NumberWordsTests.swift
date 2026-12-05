import Testing
@testable import Kotoba

@Suite struct NumberWordsTests {
    @Test func bigAmountsBecomeWords() {
        #expect(NumberWords.englishMagnitudes("around 9 to 10000000 yen") == "around 9 to 10 million yen")
        #expect(NumberWords.englishMagnitudes("about 1,500,000 yen") == "about 1.5 million yen")
        #expect(NumberWords.englishMagnitudes("2000000000 users") == "2 billion users")
    }

    @Test func otherNumbersStay() {
        #expect(NumberWords.englishMagnitudes("call 09012345678 now") == "call 09012345678 now")
        #expect(NumberWords.englishMagnitudes("in 2026 we grew 12.5%") == "in 2026 we grew 12.5%")
        #expect(NumberWords.englishMagnitudes("1234567 items") == "1234567 items")
    }
}

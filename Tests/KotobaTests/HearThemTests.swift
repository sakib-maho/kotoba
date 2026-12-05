import Testing
@testable import Kotoba

@Suite struct HearThemTests {
    @Test func splitsAfterTheLastWholeSentence() {
        let (h1, t1) = HearThemEngine.splitAtLastSentenceEnd("いただきありがとうございます。まず先月の売り上げについてご")
        #expect(h1 == "いただきありがとうございます。")
        #expect(t1 == "まず先月の売り上げについてご")
        let (h2, t2) = HearThemEngine.splitAtLastSentenceEnd("最後に何かご質問はありますか。")
        #expect(h2 == "最後に何かご質問はありますか。" && t2.isEmpty)
        let (h3, t3) = HearThemEngine.splitAtLastSentenceEnd("本日はお忙しいところお集まり")
        #expect(h3.isEmpty && t3 == "本日はお忙しいところお集まり")
    }

    @Test func aPeriodTheRecognizerAddedAtACutIsNotASentenceEnd() {
        let (h, t) = HearThemEngine.splitAtLastSentenceEnd("おはようございます。本日はお集まり。")
        #expect(h == "おはようございます。")
        #expect(t == "本日はお集まり。")
        let (h2, t2) = HearThemEngine.splitAtLastSentenceEnd("見込みです。最後に何かご質問は。")
        #expect(h2 == "見込みです。" && t2 == "最後に何かご質問は。")
        let (h3, t3) = HearThemEngine.splitAtLastSentenceEnd("減少しています。来月からは店舗向け。")
        #expect(h3 == "減少しています。" && t3 == "来月からは店舗向け。")
        let (h4, t4) = HearThemEngine.splitAtLastSentenceEnd("減少しています。来月からは店舗向けの。")
        #expect(h4 == "減少しています。" && t4 == "来月からは店舗向けの。")
    }

    @Test func aCarriedTailLosesItsFalsePeriod() {
        #expect(HearThemEngine.dropFalseEnd("本日はお集まり。") == "本日はお集まり")
        #expect(HearThemEngine.dropFalseEnd("ありがとうございます。") == "ありがとうございます。")
    }

    @Test func englishPeriodsInsideNumbersDoNotSplit() {
        let (h, t) = HearThemEngine.splitAtLastSentenceEnd("Sales grew 12.5 percent. Next we")
        #expect(h == "Sales grew 12.5 percent.")
        #expect(t == "Next we")
    }

    @Test func fillersAndWrongLanguageNoiseAreNotReadAloud() {
        #expect(!HearThemEngine.worthSaying("うん", sourceLanguage: "ja"))
        #expect(!HearThemEngine.worthSaying("えっと。", sourceLanguage: "ja"))
        #expect(!HearThemEngine.worthSaying("Inte canterou", sourceLanguage: "ja"))
        #expect(!HearThemEngine.worthSaying("Spe", sourceLanguage: "ja"))
        #expect(HearThemEngine.worthSaying("年収はいくらぐらいを求めていますか", sourceLanguage: "ja"))
        #expect(HearThemEngine.worthSaying("はい。", sourceLanguage: "ja"))
        #expect(HearThemEngine.worthSaying("電話", sourceLanguage: "ja"))
        #expect(HearThemEngine.worthSaying("Thank you", sourceLanguage: "en"))
    }

    @Test func japaneseJoinsWithoutSpace() {
        #expect(HearThemEngine.joiner("お集まり") == "")
        #expect(HearThemEngine.joiner("Thank you for") == " ")
    }
}

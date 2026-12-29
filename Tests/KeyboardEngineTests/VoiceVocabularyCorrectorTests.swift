import XCTest
@testable import KeyboardEngine

final class VoiceVocabularyCorrectorTests: XCTestCase {
    func testColognePhoneticsMatchesGermanHomophones() {
        XCTAssertEqual(VoiceVocabularyCorrector.colognePhonetics("Maier"),
                       VoiceVocabularyCorrector.colognePhonetics("Meyer"))
        XCTAssertEqual(VoiceVocabularyCorrector.colognePhonetics("Meyer"),
                       VoiceVocabularyCorrector.colognePhonetics("Mayer"))
        XCTAssertEqual(VoiceVocabularyCorrector.colognePhonetics("Lukas"),
                       VoiceVocabularyCorrector.colognePhonetics("Lucas"))
        XCTAssertEqual(VoiceVocabularyCorrector.colognePhonetics("Claudia"),
                       VoiceVocabularyCorrector.colognePhonetics("Klaudia"))
        XCTAssertEqual(VoiceVocabularyCorrector.colognePhonetics("Kibodo"),
                       VoiceVocabularyCorrector.colognePhonetics("Gibbodo"))
        XCTAssertEqual(VoiceVocabularyCorrector.colognePhonetics("Philipp"),
                       VoiceVocabularyCorrector.colognePhonetics("Filip"))
        XCTAssertEqual(VoiceVocabularyCorrector.colognePhonetics("Schmidt"),
                       VoiceVocabularyCorrector.colognePhonetics("Schmitt"))
    }

    func testRestoresPersonalWordsAndPreservesPunctuation() {
        let personal = ["Kibodo", "Claudia", "Meyer", "Lukas"]
        let input = "Hallo Klaudia, ich schreibe mit Tipwerk an Lucas Maier!"
        let result = VoiceVocabularyCorrector.apply(to: input, personalWords: personal, language: "de")
        XCTAssertEqual(result, "Hallo Claudia, ich schreibe mit Kibodo an Lukas Meyer!")
    }

    func testMergesSplitPersonalWords() {
        let personal = ["Kibodo", "OpenAI"]
        XCTAssertEqual(
            VoiceVocabularyCorrector.apply(to: "Ich teste Ki Bodo heute.", personalWords: personal, language: "de"),
            "Ich teste Kibodo heute."
        )
        XCTAssertEqual(
            VoiceVocabularyCorrector.apply(to: "Wir nutzen Kib Odo jeden Tag.", personalWords: personal, language: "de"),
            "Wir nutzen Kibodo jeden Tag."
        )
    }

    func testDoesNotOverwriteCommonStandardWords() {
        let common: Set<String> = ["haus", "gehen", "nicht", "sein", "mein", "mehr"]
        let personal = ["Hauß", "Mair"]
        let input = "Ich bin im Haus und brauche mehr Zeit."
        let result = VoiceVocabularyCorrector.apply(
            to: input,
            personalWords: personal,
            language: "de",
            isCommonWord: { common.contains($0) }
        )
        XCTAssertEqual(result, input)
    }

    func testEnglishPhoneticMatching() {
        let personal = ["Kubernetes", "Kibodo", "Phillip"]
        let input = "I deploy Kuberneetes and chat with Filip on Tipwerk."
        let result = VoiceVocabularyCorrector.apply(to: input, personalWords: personal, language: "en")
        XCTAssertEqual(result, "I deploy Kubernetes and chat with Phillip on Kibodo.")
    }
}

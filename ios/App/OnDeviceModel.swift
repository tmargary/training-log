import FoundationModels
import TrainingCore

/// The language model that is part of iOS, for everything in the app that asks it.
enum OnDeviceModel {
    enum Failure: Error {
        case deviceNotSupported, turnedOff, notReady

        func message(_ language: TrainingLanguage) -> String {
            switch self {
            case .deviceNotSupported: language.text("This iPhone does not support Apple Intelligence.", "Այս iPhone-ը չի աջակցում Apple Intelligence-ը։")
            case .turnedOff: language.text("Turn on Apple Intelligence in Settings.", "Միացրու Apple Intelligence-ը Կարգավորումներում։")
            case .notReady: language.text("The model is still downloading. Try again later.", "Մոդելը դեռ ներբեռնվում է։ Փորձիր ավելի ուշ։")
            }
        }
    }

    /// A new session each time: one request must not colour the next.
    static func session(instructions: String) throws -> LanguageModelSession {
        switch SystemLanguageModel.default.availability {
        case .available: return LanguageModelSession(instructions: instructions)
        case .unavailable(.deviceNotEligible): throw Failure.deviceNotSupported
        case .unavailable(.appleIntelligenceNotEnabled): throw Failure.turnedOff
        case .unavailable: throw Failure.notReady
        }
    }
}

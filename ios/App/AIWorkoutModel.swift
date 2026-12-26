import Foundation
import FoundationModels
import TrainingCore

/// Asks the language model that is part of iOS to choose and order the exercises. It runs on the phone.
enum AIWorkoutModel {
    enum Failure: Error { case deviceNotSupported, turnedOff, notReady }

    struct Answer: Sendable {
        let picks: [Int]
        let reason: String
    }

    @Generable
    struct Session {
        @Guide(description: "Exercise numbers from the list, in the order to do them.", .maximumCount(12))
        var exercises: [Int]
        @Guide(description: "One short sentence on why this session.")
        var reason: String
    }

    static func choose(_ prompt: String, rules: String) async throws -> Answer {
        if UITestSupport.standsInForModel { return Answer(picks: [2, 1], reason: "Chosen for the test.") }
        switch SystemLanguageModel.default.availability {
        case .available: break
        case .unavailable(.deviceNotEligible): throw Failure.deviceNotSupported
        case .unavailable(.appleIntelligenceNotEnabled): throw Failure.turnedOff
        case .unavailable: throw Failure.notReady
        }
        // A new session each time: one request must not colour the next.
        let session = LanguageModelSession(instructions: AIWorkout.instructions(rules: rules))
        let content = try await session.respond(to: prompt, generating: Session.self).content
        return Answer(picks: content.exercises, reason: content.reason)
    }
}

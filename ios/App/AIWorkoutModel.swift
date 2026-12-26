import Foundation
import FoundationModels
import TrainingCore

/// Asks the language model that is part of iOS to choose and order the exercises. It runs on the phone.
enum AIWorkoutModel {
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
        let session = try OnDeviceModel.session(instructions: AIWorkout.instructions(rules: rules))
        let content = try await session.respond(to: prompt, generating: Session.self).content
        return Answer(picks: content.exercises, reason: content.reason)
    }
}

import Foundation
import FoundationModels
import TrainingCore

/// Turns a typed request into the planner's settings with the language model that is part of iOS. It runs on
/// the phone. The model only reads the request; the exercises are chosen by the planner from the library.
enum WorkoutRequestReader {
    enum Failure: Error { case deviceNotSupported, turnedOff, notReady }

    @Generable
    enum Group: String, CaseIterable { case chest, back, shoulders, arms, core, glutes, legs, calves }

    @Generable
    enum Gear { case saved, dumbbells, bodyweight }

    @Generable
    enum Energy { case normal, low, high }

    @Generable
    struct Reading {
        @Guide(description: "Muscle groups the request wants to train or emphasise. Empty if it names none.")
        var focus: [Group]
        @Guide(description: "True only if nothing but those groups should be trained, as in 'leg day' or 'only arms'. False for a full-body workout.")
        var onlyFocus: Bool
        @Guide(description: "Muscle groups the request says to leave out, or that hurt.")
        var skipped: [Group]
        @Guide(description: "True if the lower back hurts or should be spared.")
        var sparesLowerBack: Bool
        @Guide(description: "dumbbells or bodyweight only if the request limits the equipment, otherwise saved.")
        var gear: Gear
        @Guide(description: "low if the person is tired or wants it easy, high if they want it hard, otherwise normal.")
        var energy: Energy
    }

    private static let instructions = """
    You read a request for a gym workout and fill in its settings. Use only what the request says. \
    Upper body means chest, back, shoulders and arms. Lower body means legs, glutes and calves. \
    A push day means chest, shoulders and arms. A pull day means back and arms.
    """

    static func read(_ text: String) async throws -> WorkoutRequest {
        if let fixed = UITestSupport.requestFocus {
            return WorkoutRequest(minutes: WorkoutRequest.minutes(in: text), focus: fixed)
        }
        switch SystemLanguageModel.default.availability {
        case .available: break
        case .unavailable(.deviceNotEligible): throw Failure.deviceNotSupported
        case .unavailable(.appleIntelligenceNotEnabled): throw Failure.turnedOff
        case .unavailable: throw Failure.notReady
        }
        // A new session each time: one request must not colour the next.
        let session = LanguageModelSession(instructions: instructions)
        let reading = try await session.respond(to: text, generating: Reading.self).content
        func groups(_ list: [Group]) -> [TrainingPreferences.Priority] { list.compactMap { TrainingPreferences.Priority(rawValue: $0.rawValue) } }
        let gear: String? = switch reading.gear { case .saved: nil; case .dumbbells: "dumbbells"; case .bodyweight: "bodyweight" }
        let energy: String? = switch reading.energy { case .normal: nil; case .low: "low"; case .high: "high" }
        return WorkoutRequest(minutes: WorkoutRequest.minutes(in: text), focus: groups(reading.focus), onlyFocus: reading.onlyFocus,
                              skipped: groups(reading.skipped), sparesLowerBack: reading.sparesLowerBack, gear: gear, energy: energy)
    }
}

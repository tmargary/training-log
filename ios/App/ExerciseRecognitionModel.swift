import FoundationModels
import TrainingCore

/// Asks the language model that is part of iOS what an exercise's name means, and which known exercise it is. It runs on the phone.
enum ExerciseRecognitionModel {
    @Generable
    struct Meaning {
        @Guide(description: "Other common English names of the exercise, naming its equipment and movement.", .maximumCount(4))
        var otherNames: [String]
        @Guide(description: "The muscles it mainly trains.", .maximumCount(3), .element(.anyOf(MuscleNames.order)))
        var mainMuscles: [String]
    }

    @Generable
    struct Comparison {
        @Guide(description: "Number of the exercise in the list with the most similar movement. 0 if none is similar.")
        var closest: Int
        @Guide(description: "Number of the exercise in the list that is the very same one under another name. 0 if there is none.")
        var same: Int
    }

    static func recognise(_ names: [String], with recognition: ExerciseRecognition) async throws -> ExerciseRecognition.Result {
        let meaning = try await describe(names)
        let shortlist = try await inBackground { recognition.shortlist(for: names, meaning) }
        guard !shortlist.isEmpty else { return recognition.result(same: 0, closest: 0, in: [], for: names) }
        let answer = try await compare(recognition.question(names, meaning, shortlist))
        return recognition.result(same: answer.same, closest: answer.closest, in: shortlist, for: names)
    }

    private static func describe(_ names: [String]) async throws -> ExerciseRecognition.Description {
        if UITestSupport.standsInForModel { return .init(otherNames: [], muscles: []) }
        let meaning = try await AIWorkoutModel.session(ExerciseRecognition.describing)
            .respond(to: names.joined(separator: " / "), generating: Meaning.self).content
        return .init(otherNames: meaning.otherNames, muscles: Set(meaning.mainMuscles))
    }

    private static func compare(_ question: String) async throws -> (same: Int, closest: Int) {
        if UITestSupport.standsInForModel { return (1, 1) }
        let answer = try await AIWorkoutModel.session(ExerciseRecognition.comparing).respond(to: question, generating: Comparison.self).content
        return (answer.same, answer.closest)
    }
}

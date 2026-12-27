import Foundation
import FoundationModels
import TrainingCore

/// Asks the language model that is part of iOS to put the week into words. It runs on the phone.
enum WeeklyReviewModel {
    /// What the model made of one day's facts. It is kept, so the model is asked again only when the day or the facts change.
    struct Answer: Codable, Equatable, Sendable {
        let prompt: String
        /// Nil when the model's sentences did not hold up against the facts.
        let text: String?
        /// Numbers of the facts that matter most.
        let picks: [Int]

        private static let key = "today.weeklyReview"
        static var kept: Answer? { UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(Answer.self, from: $0) } }
        func keep() { if let data = try? JSONEncoder().encode(self) { UserDefaults.standard.set(data, forKey: Self.key) } }
    }

    @Generable
    struct Review {
        @Guide(description: "Numbers of the three facts that matter most to the trainee, the most important first.", .maximumCount(3))
        var facts: [Int]
        @Guide(description: "One or two short sentences to the trainee, based only on the facts.")
        var text: String
    }

    private static let attempts = 2

    /// Whether the model can write in the language. It does not know Armenian yet.
    static func writes(_ language: TrainingLanguage) -> Bool {
        UITestSupport.standsInForModel ? language == .en : SystemLanguageModel.default.supportsLocale(language.locale)
    }

    static func review(_ prompt: String, facts: [String]) async throws -> Answer {
        if UITestSupport.standsInForModel { return Answer(prompt: prompt, text: "A steady week. Written for the test.", picks: [2, 1]) }
        var picks: [Int] = []
        for _ in 0..<attempts {
            let review = try await AIWorkoutModel.session(WeeklyReview.instructions).respond(to: prompt, generating: Review.self).content
            picks = review.facts
            if let text = WeeklyReview.checked(review.text, against: facts) { return Answer(prompt: prompt, text: text, picks: picks) }
        }
        return Answer(prompt: prompt, text: nil, picks: picks)
    }
}

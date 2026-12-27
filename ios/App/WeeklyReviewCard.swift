import SwiftUI
import TrainingCore

/// The past seven days in numbers and what stands out in them. Apple's model words it once a day where it can;
/// without it the insights stand on their own.
struct WeeklyReviewCard: View {
    let review: WeeklyReview
    let goal: String
    let language: TrainingLanguage
    @Binding var destination: TrainingDestination?
    @State private var answer = WeeklyReviewModel.Answer.kept

    @ScaledMetric(relativeTo: .subheadline) private var iconWidth = 28.0

    private static let shown = 3

    var body: some View {
        let answer = answer?.prompt == prompt ? answer : nil
        VStack(alignment: .leading, spacing: 14) {
            Text(language.text("Past 7 days", "Վերջին 7 օրը")).font(.headline)
            // An answer from before the language was changed.
            if let text = answer?.text, WeeklyReviewModel.writes(language) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(text).font(.body).fixedSize(horizontal: false, vertical: true)
                    Label(language.text("Written on this iPhone by Apple Intelligence", "Գրվել է այս iPhone-ում՝ Apple Intelligence-ով"), systemImage: "sparkles")
                        .font(.caption).foregroundStyle(Color.secondaryText)
                }.accessibilityElement(children: .combine).accessibilityIdentifier("weekly-words").transition(.opacity)
            }
            AdaptiveRow {
                metric(Double(review.week.workouts), before: Double(review.before.workouts), language.text("Workouts", "Մարզումներ"))
                metric(Double(review.week.sets), before: Double(review.before.sets), language.text("Sets", "Մոտեցումներ"))
                metric(review.week.volume, before: review.before.volume, language.text("Lifted, kg", "Բարձրացված, կգ"))
            }
            ForEach(Array(chosen(answer).enumerated()), id: \.offset) { row($0.element) }
        }
        .card()
        .motion(Motion.enter, value: answer)
        .task(id: Question(prompt: prompt, language: language)) { await ask() }
    }

    private struct Question: Equatable { let prompt: String; let language: TrainingLanguage }

    /// The model reads English best, whatever the app's language.
    private var facts: [String] { review.insights.map { $0.text(.en) } }
    private var totals: String {
        "In 7 days: \(TrainingLanguage.en.workouts(review.week.workouts)). In the 7 days before: \(TrainingLanguage.en.workouts(review.before.workouts))."
    }
    private var prompt: String { review.prompt(facts: facts, goal: goal) + "\n" + totals }

    private func ask() async {
        guard !review.insights.isEmpty, answer?.prompt != prompt, WeeklyReviewModel.writes(language) else { return }
        let asked = prompt
        guard let new = try? await WeeklyReviewModel.review(asked, facts: facts + [totals]), !Task.isCancelled else { return }
        new.keep()
        answer = new
    }

    /// The model's choice first, then the order of the review.
    private func chosen(_ answer: WeeklyReviewModel.Answer?) -> [WeeklyReview.Insight] {
        let all = Array(review.insights.indices)
        let picked = (answer?.picks ?? []).map { $0 - 1 }.filter(all.contains)
        var seen = Set<Int>()
        return (picked + all).filter { seen.insert($0).inserted }.prefix(Self.shown).map { review.insights[$0] }
    }

    @ViewBuilder
    private func row(_ insight: WeeklyReview.Insight) -> some View {
        let label = Label { Text(insight.text(language)).font(.subheadline).multilineTextAlignment(.leading) } icon: {
            Image(systemName: insight.symbol).foregroundStyle(Color.brand).frame(width: iconWidth)
        }
        if case .record(let exercise, _, _, _) = insight {
            Button { destination = .exercise(exercise) } label: {
                HStack { label; Spacer(minLength: 8); DisclosureChevron() }.frame(minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityIdentifier("weekly-insight")
        } else { label.accessibilityElement(children: .combine).accessibilityIdentifier("weekly-insight") }
    }

    private func metric(_ value: Double, before: Double, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(language.number(value, digits: 0)).font(.system(.title, design: .rounded).bold()).lineLimit(1).minimumScaleFactor(0.6).rollingNumber(value)
            Text(label).font(.subheadline).foregroundStyle(Color.secondaryText)
            Text(language.text("before: ", "նախորդը՝ ") + language.number(before, digits: 0)).font(.caption).monospacedDigit().foregroundStyle(Color.secondaryText)
        }.frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
    }
}

extension WeeklyReview.Insight {
    var symbol: String {
        switch self {
        case .record: "trophy.fill"
        case .pause: "calendar"
        case .sets: "chart.bar.fill"
        case .short: "figure.arms.open"
        case .sleep: "bed.double.fill"
        case .weight: "scalemass.fill"
        case .effort: "gauge.with.dots.needle.67percent"
        }
    }

    func text(_ language: TrainingLanguage) -> String {
        switch self {
        case .record(let exercise, let now, let before, let count):
            let kilograms = "\(language.number(before, digits: 1)) → \(language.kilograms(now, digits: 1))"
            let others = count > 1 ? language.text(" Records in \(language.exercises(count)).", " Ռեկորդ՝ \(language.exercises(count))։") : ""
            return language.text("New record in \(exercise.en): estimated max \(kilograms).", "Նոր ռեկորդ՝ «\(exercise.hy)», գնահատված առավելագույնը՝ \(kilograms)։") + others
        case .pause(let days):
            return language.text("Last workout \(days) days ago. An easy one is a good way back.", "Վերջին մարզումը \(days) օր առաջ էր։ Թեթև մարզումը լավ վերադարձ է։")
        case .sets(let now, let before):
            let change = abs(now - before), isMore = now > before
            return language.text("\(change) \(isMore ? "more" : "fewer") \(change == 1 ? "set" : "sets") than in the 7 days before.",
                                 "\(change) մոտեցում \(isMore ? "ավելի" : "պակաս"), քան նախորդ 7 օրում։")
        case .short(let muscle, let sets, let target):
            let name = MuscleNames.name(muscle, language)
            return language.text("\(name): \(sets) of \(target) weekly sets. Add some next time.", "\(name)՝ շաբաթական \(target) մոտեցումից \(sets)-ը։ Հաջորդ անգամ ավելացրու։")
        case .sleep(let hours, let short, let nights):
            let average = language.number(hours, digits: 1)
            return language.text("Slept \(average) h on average. Under 7 h on \(short) of \(nights) nights.", "Միջին քունը՝ \(average) ժ։ \(nights) գիշերից \(short)-ը՝ 7 ժամից քիչ։")
        case .weight(let change):
            let kilograms = language.kilograms(change, digits: 1, signed: true)
            return language.text("Average body weight \(kilograms) against the week before.", "Մարմնի միջին քաշը՝ \(kilograms) նախորդ շաբաթվա համեմատ։")
        case .effort(let reserve):
            let left = language.number(reserve, digits: 1)
            return language.text("Sets ended with \(left) reps left on average.", "Մոտեցումներն ավարտվել են միջինը \(left) կրկնության պահուստով։")
        }
    }
}

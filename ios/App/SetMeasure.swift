import SwiftUI
import TrainingCore

/// How the sets of one exercise are typed and shown.
struct SetMeasure: Equatable {
    let unit: ExerciseUnit
    /// Only for exercises counted in time.
    var time = TimeUnit.seconds
    /// What the machine is set to. Nil when there is nothing to set.
    var level: CardioLevel?

    /// The name of the amount.
    func label(_ language: TrainingLanguage) -> String { unit == .s ? time.label(language) : unit.label(language) }

    /// Weight and amount of one set, such as `60 kg × 8` or `20 min · level 8`, or nil without an amount.
    func load(weight: Double?, amount: Double?, level: Double? = nil, _ language: TrainingLanguage) -> String? {
        amount.map { amount in
            [(unit.needsWeight ? weight.map { language.kilograms($0) + " × " } ?? "" : "") + self.amounts([amount], language), text(level, language)]
                .compactMap { $0 }.joined(separator: " · ")
        }
    }

    /// Sets as short lines. Neighbours with the same style, weight and level share one, such as `60 kg × 8, 8, 7` or `Wide · 50 kg × 12`.
    func lines(_ sets: [WorkoutSet], _ language: TrainingLanguage) -> [String] {
        var groups: [(style: SetStyle, weight: Double?, level: Double?, amounts: [Double])] = []
        for set in sets {
            guard let amount = set.amount else { continue }
            if let last = groups.last, last.style == set.style, last.weight == set.weightKg, last.level == set.level { groups[groups.count - 1].amounts.append(amount) }
            else { groups.append((set.style, set.weightKg, set.level, [amount])) }
        }
        return groups.map { group in
            let amounts = self.amounts(group.amounts, language)
            let load = unit.needsWeight ? group.weight.map { "\(language.kilograms($0)) × \(amounts)" } ?? amounts : amounts
            return [group.style.label(language), load, text(group.level, language)].compactMap { $0 }.joined(separator: " · ")
        }
    }

    private func amounts(_ values: [Double], _ language: TrainingLanguage) -> String {
        guard unit == .s, time == .minutes else { return values.map { language.number($0) }.joined(separator: ", ") + (unit == .reps ? "" : " " + unit.label(language)) }
        return values.map(time.text).joined(separator: ", ") + " " + language.minuteUnit
    }

    /// The level is shown even where the exercise has none now, as after merging it into another one.
    private func text(_ value: Double?, _ language: TrainingLanguage) -> String? {
        value.map { (level ?? .level).text(language.number($0), language) }
    }
}

extension WorkoutStore {
    func measure(of exercise: ExerciseDefinition) -> SetMeasure {
        guard exercise.unit == .s else { return SetMeasure(unit: exercise.unit) }
        return SetMeasure(unit: .s, time: data.timeUnit(for: exercise.id), level: Cardio.level(of: exercise.id))
    }

    /// Lets the user choose minutes or seconds for a timed exercise. Nil for other exercises.
    func timeUnit(of exercise: ExerciseDefinition) -> Binding<TimeUnit>? {
        guard exercise.unit == .s else { return nil }
        return Binding(get: { self.data.timeUnit(for: exercise.id) }, set: { new in
            self.updateData { data in
                var preferences = data.exercisePreferences(for: exercise.id)
                preferences.timeUnit = new
                try data.setExercisePreferences(preferences, for: exercise.id)
            }
        })
    }

    /// Sets and target range of a planned exercise, such as `3 × 8–12` or `1 × 10–20 min`.
    func target(of id: String, sets: Int, low: Double, high: Double, _ language: TrainingLanguage) -> String {
        language.target(sets: sets, low: low, high: high, measure: exercise(id).map { measure(of: $0) }, bothSides: profile(for: id)?.bothSides == true)
    }
}

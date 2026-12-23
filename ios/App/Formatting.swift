import Foundation
import TrainingCore

/// The one place that turns values into text, so numbers, units and dates match on every screen.
extension TrainingLanguage {
    /// The language chosen in Settings, for text created outside a view.
    static var current: TrainingLanguage {
        UserDefaults.standard.string(forKey: "training.language").flatMap(TrainingLanguage.init(rawValue:)) ?? .en
    }

    /// Up to two decimals, or exactly `digits` when given.
    func number(_ value: Double, digits: Int? = nil, signed: Bool = false) -> String {
        let style = FloatingPointFormatStyle<Double>.number.locale(locale).precision(digits.map { .fractionLength($0) } ?? .fractionLength(0...2))
        return value.formatted(signed ? style.sign(strategy: .always()) : style)
    }

    var kilogramUnit: String { text("kg", "կգ") }
    func kilograms(_ value: Double, digits: Int? = nil, signed: Bool = false) -> String {
        "\(number(value, digits: digits, signed: signed)) \(kilogramUnit)"
    }
    func percent(_ value: Double) -> String { number(value, digits: 1, signed: true) + "%" }
    func minutes(_ value: Int) -> String { "\(value) \(text("min", "րոպե"))" }
    func seconds(_ value: Int) -> String { "\(value) \(text("s", "վ"))" }
    func sets(_ count: Int) -> String { "\(count) \(text(count == 1 ? "set" : "sets", "մոտեցում"))" }
    func exercises(_ count: Int) -> String { "\(count) \(text(count == 1 ? "exercise" : "exercises", "վարժություն"))" }
    func workouts(_ count: Int) -> String { "\(count) \(text(count == 1 ? "workout" : "workouts", "մարզում"))" }
    /// Sets and target range, such as `3 × 8–12`.
    func target(sets: Int, low: Double, high: Double) -> String { "\(sets) × \(number(low))–\(number(high))" }

    /// Readable form of a stored `yyyy-MM-dd` day. The year appears only when it is not the current one.
    func day(_ stored: String, now: Date = Date()) -> String {
        guard let date = MetricService.date(stored) else { return stored }
        let style = Date.FormatStyle(locale: locale).day().month(.abbreviated)
        return date.formatted(Calendar.current.isDate(date, equalTo: now, toGranularity: .year) ? style : style.year())
    }
}

extension ExerciseUnit {
    /// Weight and amount of one set, such as `60 kg × 8`, or nil without an amount.
    func load(weight: Double?, amount: Double?, _ language: TrainingLanguage) -> String? {
        amount.map { amount in
            (needsWeight ? weight.map { language.kilograms($0) + " × " } ?? "" : "")
                + language.number(amount) + (self == .reps ? "" : " " + label(language))
        }
    }

    /// Sets as short lines. Neighbours with the same weight share one, such as `60 kg × 8, 8, 7`.
    func lines(_ sets: [WorkoutSet], _ language: TrainingLanguage) -> [String] {
        var groups: [(weight: Double?, amounts: [Double])] = []
        for set in sets {
            guard let amount = set.amount else { continue }
            if let last = groups.last, last.weight == set.weightKg { groups[groups.count - 1].amounts.append(amount) }
            else { groups.append((set.weightKg, [amount])) }
        }
        return groups.map { group in
            let amounts = group.amounts.map { language.number($0) }.joined(separator: ", ") + (self == .reps ? "" : " " + label(language))
            return needsWeight ? group.weight.map { "\(language.kilograms($0)) × \(amounts)" } ?? amounts : amounts
        }
    }
}

extension Error {
    /// Text to show the user, in the app language when the error comes from the app itself.
    var userMessage: String { (self as? any BilingualError)?.message(.current) ?? localizedDescription }
}

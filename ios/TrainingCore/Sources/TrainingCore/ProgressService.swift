import Foundation

public struct MetricField: Identifiable, Sendable {
    public let id: String
    public let en: String
    public let hy: String
    public let maximum: Double
    public init(_ id: String, _ en: String, _ hy: String, maximum: Double = 500) {
        self.id = id; self.en = en; self.hy = hy; self.maximum = maximum
    }
    public func label(_ language: TrainingLanguage) -> String { language.text(en, hy) }
}

public enum MetricKind: String, CaseIterable, Sendable {
    case weights, body, inbody
    public func title(_ language: TrainingLanguage) -> String {
        switch self {
        case .weights: language.text("Body weight", "Մարմնի քաշ")
        case .body: language.text("Measurements", "Չափումներ")
        case .inbody: "InBody"
        }
    }
    public var fields: [MetricField] {
        switch self {
        case .weights: [MetricField("kg", "Weight · kg", "Քաշ · կգ")]
        case .body: [MetricField("waist", "Waist · cm", "Գոտկատեղ · սմ"), MetricField("chest", "Chest · cm", "Կրծքավանդակ · սմ"), MetricField("hips", "Hips · cm", "Կոնքեր · սմ"), MetricField("neck", "Neck · cm", "Պարանոց · սմ"), MetricField("arm", "Arm · cm", "Բազուկ · սմ"), MetricField("thigh", "Thigh · cm", "Ազդր · սմ")]
        case .inbody: [MetricField("weight", "Weight · kg", "Քաշ · կգ"), MetricField("pbf", "Body fat · %", "Ճարպ · %", maximum: 100), MetricField("smm", "Skeletal muscle · kg", "Կմախքային մկաններ · կգ"), MetricField("ffm", "Fat-free mass · kg", "Անճարպ զանգված · կգ")]
        }
    }
}

public struct MetricService: Sendable {
    public init() {}
    public func record(kind: MetricKind, date: String, values: [String: String], original: JSONValue = .object([:])) throws -> JSONValue {
        var record = original.object ?? [:]
        var count = 0
        for field in kind.fields {
            let text = values[field.id, default: ""].trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
            if text.isEmpty { record.removeValue(forKey: field.id); continue }
            guard let n = Double(text), n.isFinite, n > 0, n <= field.maximum else { throw DataError.invalid(field.en) }
            record[field.id] = .numeric(n); count += 1
        }
        guard count > 0 else { throw DataError.invalid("measurement (enter at least one value)") }
        record["date"] = .string(date)
        return .object(record)
    }
    public static func day(_ date: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}

public struct StrengthPoint: Identifiable, Sendable {
    public let id: UUID
    public let date: Date
    public let exercise: ExerciseDefinition
    public let estimatedMax: Double
}

public struct ProgressService: Sendable {
    public init() {}
    /// Same RIR-adjusted Epley rule as the web app: unknown RIR = 2; cap at 15 effective reps.
    public func strength(_ workouts: [WorkoutSession]) -> [StrengthPoint] {
        workouts.filter { $0.status == .completed }.flatMap { workout in
            workout.exercises.compactMap { exercise in
                guard exercise.definition.unit == .reps || exercise.definition.unit == .side else { return nil }
                let best = exercise.sets.filter(\.isLogged).compactMap { set -> Double? in
                    guard let weight = set.weightKg, weight > 0, let amount = set.amount, amount > 0 else { return nil }
                    let effective = amount + Double(set.rir ?? 2)
                    guard effective <= 15 else { return nil }
                    return weight * (1 + effective / 30)
                }.max()
                return best.map { StrengthPoint(id: exercise.id, date: workout.startedAt, exercise: exercise.definition, estimatedMax: $0) }
            }
        }.sorted { $0.date < $1.date }
    }
}

public struct NutritionService: Sendable {
    public static let fields = [MetricField("kcal", "Calories · kcal", "Կալորիաներ · կկալ", maximum: 20000), MetricField("maintenance", "Maintenance · kcal", "Պահպանման կալորիաներ · կկալ", maximum: 20000), MetricField("proteinG", "Protein · g", "Սպիտակուց · գ", maximum: 2000), MetricField("carbsG", "Carbohydrates · g", "Ածխաջրեր · գ", maximum: 2000), MetricField("fatG", "Fat · g", "Ճարպ · գ", maximum: 2000), MetricField("palms", "Protein portions · palms", "Սպիտակուց · ափ"), MetricField("cups", "Carbohydrate portions · cups", "Ածխաջրեր · բուռ"), MetricField("thumbs", "Fat portions · thumbs", "Ճարպ · բութ մատ"), MetricField("fists", "Vegetables · fists", "Բանջարեղեն · բռունցք")]
    public init() {}
    public func targets(_ values: [String: String], original: JSONValue) throws -> JSONValue {
        var target = original.object ?? [:]
        for field in Self.fields {
            let raw = values[field.id, default: ""].trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
            if raw.isEmpty { target.removeValue(forKey: field.id); continue }
            guard let n = Double(raw), n.isFinite, n >= 0, n <= field.maximum else { throw DataError.invalid(field.en) }
            target[field.id] = .numeric(n)
        }
        return .object(target)
    }
    /// Largest-remainder split keeps the four meals equal to the entered daily total.
    public func meals(total: Double, column: Int) -> [Double] {
        guard total.isFinite, total >= 0, total <= 20000 else { return [] }
        let weights = [[2.0, 2, 1, 2], [2, 2, 2, 2], [1, 2, 1, 2], [1, 2, 0, 2]][min(3, max(0, column))]
        let factor = (total * 2).rounded() == total * 2 ? 2.0 : 100.0
        let units = (total * factor).rounded()
        let exact = weights.map { units * $0 / weights.reduce(0, +) }
        var split = exact.map { floor($0) }
        let remainder = Int(units - split.reduce(0, +))
        let order = (0..<4).sorted { a, b in
            let left = exact[a] - split[a], right = exact[b] - split[b]
            return left == right ? a < b : left > right
        }
        for i in order.prefix(remainder) { split[i] += 1 }
        return split.map { $0 / factor }
    }
}

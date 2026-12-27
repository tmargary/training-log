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
    case weights, body, inbody, sleep
    public func title(_ language: TrainingLanguage) -> String {
        switch self {
        case .weights: language.text("Body weight", "Մարմնի քաշ")
        case .body: language.text("Measurements", "Չափումներ")
        case .inbody: "InBody"
        case .sleep: language.text("Sleep", "Քուն")
        }
    }
    public var fields: [MetricField] {
        switch self {
        case .weights: [MetricField("kg", "Weight · kg", "Քաշ · կգ")]
        case .body: [MetricField("waist", "Waist · cm", "Գոտկատեղ · սմ"), MetricField("chest", "Chest · cm", "Կրծքավանդակ · սմ"), MetricField("hips", "Hips · cm", "Կոնքեր · սմ"), MetricField("neck", "Neck · cm", "Պարանոց · սմ"), MetricField("arm", "Arm · cm", "Բազուկ · սմ"), MetricField("thigh", "Thigh · cm", "Ազդր · սմ")]
        case .inbody: [MetricField("weight", "Weight · kg", "Քաշ · կգ"), MetricField("pbf", "Body fat · %", "Ճարպ · %", maximum: 100), MetricField("smm", "Skeletal muscle · kg", "Կմախքային մկաններ · կգ"), MetricField("ffm", "Fat-free mass · kg", "Անճարպ զանգված · կգ")]
        case .sleep: [MetricField("hours", "Sleep · hours", "Քուն · ժամ", maximum: 24)]
        }
    }
}

public struct MetricService: Sendable {
    public init() {}
    public func record(kind: MetricKind, date: String, values: [String: String], original: JSONValue = .object([:])) throws -> JSONValue {
        var record = original.object ?? [:]
        var count = 0
        for field in kind.fields {
            let text = values[field.id, default: ""].trimmingCharacters(in: .whitespacesAndNewlines)
            if text.isEmpty { record.removeValue(forKey: field.id); continue }
            guard let n = Double(userInput: text), n > 0, n <= field.maximum else { throw DataError.invalid(field.en) }
            record[field.id] = .numeric(n); count += 1
        }
        guard count > 0 else { throw DataError.invalid("measurement (enter at least one value)") }
        record["date"] = .string(date)
        // What the user saves is theirs: a later sync must not replace it.
        if record["src"]?.string == "health" { record["src"] = nil }
        return .object(record)
    }
    public static func day(_ date: Date) -> String { dayFormatter().string(from: date) }
    /// Parses a strict `yyyy-MM-dd` calendar day in the current time zone.
    public static func date(_ day: String) -> Date? {
        let formatter = dayFormatter()
        guard let date = formatter.date(from: day), formatter.string(from: date) == day else { return nil }
        return date
    }
    private static func dayFormatter() -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.isLenient = false
        return formatter
    }
}

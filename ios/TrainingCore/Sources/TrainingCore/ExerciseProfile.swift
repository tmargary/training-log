import Foundation

public struct ExerciseProfile: Codable, Sendable {
    public let roles: [String: Double]
    public let pattern: String
    public let area: String
    public let demand: Int
    public let bodyweight: Bool
    public let dumbbell: Bool
    public let increment: Double
    /// Default bar weight in kilograms, for barbell exercises only.
    public let bar: Double?
    public let noEstimate: Bool
    public let frames: [String]
    public let range: [Double]
    public let formHy: String
    public let formEn: String
    public let mistakesHy: String
    public let mistakesEn: String
    public let video: String
}

public struct ExerciseLibraryService: Sendable {
    public init() {}
    public func record(name: String, armenian: String, unit: ExerciseUnit, note: String, media: String, original: JSONValue = .object([:])) throws -> JSONValue {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= 200 else { throw DataError.invalid("exercise name") }
        let media = media.trimmingCharacters(in: .whitespacesAndNewlines)
        if !media.isEmpty {
            guard let url = URL(string: media), url.scheme == "https", url.host != nil else { throw DataError.invalid("media URL (use https)") }
        }
        var value = original.object ?? [:]
        value["name"] = .string(name); value["hy"] = .string(armenian.isEmpty ? name : armenian)
        value["unit"] = .string(unit.rawValue); value["note"] = .string(note); value["media"] = .string(media)
        return .object(value)
    }
}

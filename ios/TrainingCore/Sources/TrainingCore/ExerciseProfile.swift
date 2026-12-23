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
    /// Other words that find the exercise, such as its equipment and muscles.
    public let search: String?
    /// A hold done once on each side.
    public let bothSides: Bool?

    /// An exercise without technique notes or a place in the planner, from the library or added by the user.
    init(roles: [String: Double], bodyweight: Bool = false, increment: Double = 2.5, noEstimate: Bool = false, frames: [String] = [], search: String? = nil) {
        self.roles = roles; self.bodyweight = bodyweight; self.increment = increment; self.noEstimate = noEstimate; self.frames = frames; self.search = search
        pattern = ""; area = ""; demand = 1; dumbbell = false; bar = nil; range = [8, 12]
        formHy = ""; formEn = ""; mistakesHy = ""; mistakesEn = ""; video = ""; bothSides = nil
    }

    /// Muscles the exercise mainly trains, in the given display order.
    public func primaryMuscles(order: [String]) -> [String] { Self.primaryMuscles(roles: roles, order: order) }
    static func primaryMuscles(roles: [String: Double], order: [String]) -> [String] { order.filter { roles[$0, default: 0] >= 1 } }
}

public extension TrainingData {
    /// Muscles chosen for one of the user's exercises: 1 for main ones, 0.5 for assisting ones.
    func chosenMuscles(of id: String) -> [String: Double] {
        (records("exercises")[id]?["muscles"].object ?? [:]).compactMapValues(\.number).filter { [0.5, 1].contains($0.value) }
    }

    /// Muscle data of the user's exercises that have some.
    var ownProfiles: [String: ExerciseProfile] {
        Dictionary(uniqueKeysWithValues: records("exercises").keys.compactMap { id in
            let roles = chosenMuscles(of: id)
            return roles.isEmpty ? nil : (id, ExerciseProfile(roles: roles))
        })
    }
}

public struct ExerciseLibraryService: Sendable {
    public init() {}
    public func record(name: String, armenian: String, unit: ExerciseUnit, note: String, media: String, muscles: [String: Double] = [:], original: JSONValue = .object([:])) throws -> JSONValue {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= 200 else { throw DataError.invalid("exercise name") }
        let media = media.trimmingCharacters(in: .whitespacesAndNewlines)
        if !media.isEmpty {
            guard let url = URL(string: media), url.scheme == "https", url.host != nil else { throw DataError.invalid("media URL (use https)") }
        }
        var value = original.object ?? [:]
        value["name"] = .string(name); value["hy"] = .string(armenian.isEmpty ? name : armenian)
        value["unit"] = .string(unit.rawValue); value["note"] = .string(note); value["media"] = .string(media)
        value["muscles"] = muscles.isEmpty ? nil : .object(muscles.mapValues(JSONValue.numeric))
        return .object(value)
    }
}

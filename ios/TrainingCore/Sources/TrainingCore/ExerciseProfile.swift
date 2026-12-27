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
    init(roles: [String: Double], bodyweight: Bool = false, increment: Double = 2.5, noEstimate: Bool = false, frames: [String] = [], search: String? = nil, bothSides: Bool? = nil) {
        self.roles = roles; self.bodyweight = bodyweight; self.increment = increment; self.noEstimate = noEstimate; self.frames = frames; self.search = search
        pattern = ""; area = ""; demand = 1; dumbbell = false; bar = nil; range = [8, 12]
        formHy = ""; formEn = ""; mistakesHy = ""; mistakesEn = ""; video = ""; self.bothSides = bothSides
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

    /// Pictures added to one of the user's exercises, in the order they are shown.
    func chosenPictures(of id: String) -> [String] {
        (records("exercises")[id]?["frames"].array ?? []).compactMap(\.string).filter { $0.hasPrefix(ExerciseLibraryService.picturePrefix) }
    }

    /// The app's exercise whose pictures one of the user's exercises shows until it has its own.
    func pictureSource(of id: String) -> String? { chosenPictures(of: id).isEmpty ? records("exercises")[id]?["picturesOf"].string : nil }

    /// Muscle and picture data of the user's exercises that have some. `known` are the app's exercises, whose pictures they may show.
    func ownProfiles(known: [String: ExerciseProfile] = [:]) -> [String: ExerciseProfile] {
        Dictionary(uniqueKeysWithValues: records("exercises").keys.compactMap { id in
            let roles = chosenMuscles(of: id), frames = pictureSource(of: id).flatMap { known[$0]?.frames } ?? chosenPictures(of: id)
            return roles.isEmpty && frames.isEmpty ? nil : (id, ExerciseProfile(roles: roles, frames: frames))
        })
    }
}

public struct ExerciseLibraryService: Sendable {
    public init() {}
    /// Pictures are kept in the exercise itself, so that they travel with backups.
    public static let picturePrefix = "data:image/jpeg;base64,"
    public static let pictureLimit = 6
    private static let pictureSize = 400_000

    public func record(name: String, armenian: String, unit: ExerciseUnit, note: String, media: String, muscles: [String: Double] = [:], pictures: [String] = [], picturesOf: String? = nil, original: JSONValue = .object([:])) throws -> JSONValue {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= 200 else { throw DataError.invalid("exercise name") }
        let media = media.trimmingCharacters(in: .whitespacesAndNewlines)
        if !media.isEmpty {
            guard let url = URL(string: media), url.scheme == "https", url.host != nil else { throw DataError.invalid("media URL (use https)") }
        }
        guard pictures.count <= Self.pictureLimit, pictures.allSatisfy({ $0.hasPrefix(Self.picturePrefix) && $0.utf8.count <= Self.pictureSize }) else {
            throw DataError.invalid("pictures (at most \(Self.pictureLimit) small ones)")
        }
        var value = original.object ?? [:]
        value["frames"] = pictures.isEmpty ? nil : .array(pictures.map(JSONValue.string))
        value["picturesOf"] = picturesOf.map(JSONValue.string)
        value["name"] = .string(name); value["hy"] = .string(armenian.isEmpty ? name : armenian)
        value["unit"] = .string(unit.rawValue); value["note"] = .string(note); value["media"] = .string(media)
        value["muscles"] = muscles.isEmpty ? nil : .object(muscles.mapValues(JSONValue.numeric))
        return .object(value)
    }
}

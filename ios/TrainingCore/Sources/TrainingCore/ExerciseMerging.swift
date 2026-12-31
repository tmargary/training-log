import Foundation

/// The exercise that another one is recorded as from now on, and the style its sets were done in.
public struct ExerciseLink: Equatable, Sendable {
    public let target: ExerciseDefinition
    public let style: SetStyle

    public init(target: ExerciseDefinition, style: SetStyle = .standard) {
        self.target = target
        self.style = style
    }
}

public extension TrainingData {
    /// Records every workout, preference and replacement of an exercise under another one, and remembers it for later imports.
    mutating func merge(_ id: String, into link: ExerciseLink) throws {
        let target = link.target.id
        guard id != target else { throw DataError.invalid("exercise") }
        try rename(id, to: link)
        var links = storedLinks
        for (source, stored) in links where stored["ex"].string == id {
            links[source] = Self.stored(ExerciseLink(target: link.target, style: Self.style(stored) == .standard ? link.style : Self.style(stored)))
        }
        links[target] = nil
        links[id] = Self.stored(link)
        storedLinks = links
    }

    /// Exercises the user looked at and wants to keep as they are.
    var separateExercises: Set<String> { Set(storedLinks.filter { $0.value["ex"].string == $0.key }.keys) }

    mutating func keepSeparate(_ id: String) { storedLinks[id] = .object(["ex": .string(id)]) }

    /// Exercises of the user or of an imported file, with the number of workouts they appear in, most trained first.
    func ownExercises(except builtIn: Set<String>) -> [(exercise: ExerciseDefinition, workouts: Int)] {
        var found: [String: (exercise: ExerciseDefinition, workouts: Int)] = [:]
        for (id, record) in records("exercises") where !builtIn.contains(id) {
            guard let name = record["name"].string, !name.isEmpty else { continue }
            let unit = record["unit"].string.flatMap(ExerciseUnit.init(rawValue:)) ?? .reps
            found[id] = (ExerciseDefinition(id: id, en: name, hy: record["hy"].string ?? name, unit: unit), 0)
        }
        for workout in workouts {
            let used = Dictionary(workout.exercises.map { ($0.definition.id, $0.definition) }, uniquingKeysWith: { first, _ in first })
            for (id, definition) in used where !builtIn.contains(id) { found[id, default: (definition, 0)].workouts += 1 }
        }
        return found.values.sorted { ($0.workouts, $1.exercise.id) > ($1.workouts, $0.exercise.id) }
    }
}

extension TrainingData {
    /// Kept beside the other settings, so every backup carries it and the web app ignores it.
    static let linksKey = "exerciseLinks"

    var storedLinks: [String: JSONValue] {
        get { records("settings")[Self.linksKey]?.object ?? [:] }
        set { setRecord(newValue.isEmpty ? nil : .object(newValue), id: Self.linksKey, collection: "settings") }
    }

    /// Repeats earlier merges on data from a file, so its workouts are recognised as the ones already here.
    mutating func apply(_ links: [String: JSONValue], catalog: [ExerciseDefinition]) {
        let definitions = Dictionary(catalog.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for (id, stored) in links.sorted(by: { $0.key < $1.key }) {
            guard let target = stored["ex"].string.flatMap({ definitions[$0] }), target.id != id else { continue }
            // A file can count the same exercise differently. It stays separate then.
            var renamed = self
            if (try? renamed.rename(id, to: ExerciseLink(target: target, style: Self.style(stored)))) != nil { self = renamed }
        }
    }

    private static func stored(_ link: ExerciseLink) -> JSONValue {
        .object(["ex": .string(link.target.id)].merging(link.style == .standard ? [:] : ["style": .string(link.style.rawValue)]) { $1 })
    }

    private static func style(_ stored: JSONValue) -> SetStyle { stored["style"].string.flatMap(SetStyle.init(rawValue:)) ?? .standard }

    private mutating func rename(_ id: String, to link: ExerciseLink) throws {
        for index in workouts.indices { try workouts[index].rename(id, to: link) }
        moveDefinition(id, to: link.target)
        moveSettings(id, to: link.target.id)
        try renameKept(id, to: link.target.id)
    }

    /// Keeps the notes and media of the merged exercise when the other one has no changes of its own.
    private mutating func moveDefinition(_ id: String, to target: ExerciseDefinition) {
        let definitions = records("exercises")
        guard let old = definitions[id]?.object else { return }
        setRecord(nil, id: id, collection: "exercises")
        let kept = old.filter { ["note", "media"].contains($0.key) && $0.value.string?.isEmpty == false }
        guard !kept.isEmpty, definitions[target.id] == nil else { return }
        let names: [String: JSONValue] = ["name": .string(target.en), "hy": .string(target.hy), "unit": .string(target.unit.rawValue)]
        setRecord(.object(names.merging(kept) { $1 }), id: target.id, collection: "exercises")
    }

    private mutating func moveSettings(_ id: String, to target: String) {
        let settings = records("settings")
        for key in ["inc", "bar", "timeUnit", "swaps"] {
            guard var values = settings[key]?.object else { continue }
            if let value = values.removeValue(forKey: id), values[target] == nil { values[target] = value }
            if key == "swaps" { values = values.mapValues { $0 == .string(id) ? .string(target) : $0 }.filter { $0.value != .string($0.key) } }
            if .object(values) != settings[key] { setRecord(.object(values), id: key, collection: "settings") }
        }
        if let lessOften = settings["suggestLess"]?.array, lessOften.contains(.string(id)) {
            let others = lessOften.filter { $0 != .string(id) }
            setRecord(.array(others.contains(.string(target)) ? others : others + [.string(target)]), id: "suggestLess", collection: "settings")
        }
    }
}

extension WorkoutSession {
    /// The imported record changes with the workout, so exporting it and importing its file again both stay consistent.
    fileprivate mutating func rename(_ id: String, to link: ExerciseLink) throws {
        guard exercises.contains(where: { $0.definition.id == id }) else { return }
        for index in exercises.indices where exercises[index].definition.id == id {
            try exercises[index].become(link)
        }
        guard var record = webRecord?.object, let rows = record["exercises"]?.array else { return }
        record["exercises"] = .array(rows.map { $0["ex"].string == id ? $0.renamed(to: link) : $0 })
        webRecord = .object(record)
    }
}

extension WorkoutExercise {
    /// Turns into another exercise with the same sets. Sets without a style take the link's.
    mutating func become(_ link: ExerciseLink) throws {
        guard definition.unit.isConvertible(to: link.target.unit) else { throw DataError.invalid("exercise unit") }
        definition = link.target
        webRecord = webRecord?.renamed(to: link)
        let styles = SetStyle.options(for: link.target.unit)
        for index in sets.indices {
            let style = sets[index].style == .standard ? link.style : sets[index].style
            sets[index].style = styles.contains(style) ? style : .standard
        }
    }
}

private extension JSONValue {
    /// An exercise row of a web record under the linked exercise.
    func renamed(to link: ExerciseLink) -> JSONValue {
        guard var fields = object else { return self }
        if fields["ex"] != nil {
            fields["ex"] = .string(link.target.id)
            fields["displayName"] = .string(link.target.en)
            fields["unit"] = .string(link.target.unit.rawValue)
        }
        if link.style != .standard, let sets = fields["sets"]?.array {
            fields["sets"] = .array(sets.map { set in
                guard var values = set.object, values["style"] == nil else { return set }
                values["style"] = .string(link.style.rawValue)
                return .object(values)
            })
        }
        return .object(fields)
    }
}

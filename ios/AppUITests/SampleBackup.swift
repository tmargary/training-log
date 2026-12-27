import Foundation

/// Web-format backup used to seed isolated UI-test stores.
enum SampleBackup {
    /// A finished workout from another app, with its names for two known exercises and one that is unknown.
    static func otherApp() throws -> String {
        let start = Date().addingTimeInterval(-90 * 86_400).timeIntervalSince1970 * 1000
        let exercises = ["LAT PULL-DOWN", "Single-Leg Seated Leg Curl", "Atlas Stone"].map { name in
            ["ex": name, "sets": [["done": true, "w": 20, "r": 10, "at": start + 60_000] as [String: Any]]] as [String: Any]
        }
        let session: [String: Any] = ["id": "other-1", "status": "done", "startedAt": start, "finishedAt": start + 2_700_000, "exercises": exercises]
        let backup: [String: Any] = ["app": "w26", "version": 1, "sessions": ["other-1": session]]
        return String(decoding: try JSONSerialization.data(withJSONObject: backup), as: UTF8.self)
    }

    /// Synthetic history relative to today: seven program weeks, weigh-ins and an active workout with a record.
    static func make(earlierThisWeek: Int = 0, goal: String = "") throws -> String {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        func date(_ daysAgo: Int) -> Date { calendar.date(byAdding: .day, value: -daysAgo, to: Date())! }
        func session(_ id: String, daysAgo: Int, routine: String, active: Bool = false, lifts: [(String, Double)]) -> [String: Any] {
            let start = (active ? Date().addingTimeInterval(-2700) : date(daysAgo)).timeIntervalSince1970 * 1000
            var value: [String: Any] = ["id": id, "day": routine, "date": formatter.string(from: date(daysAgo)), "status": active ? "active" : "done", "startedAt": start]
            if !active { value["finishedAt"] = start + 2_700_000 }
            value["exercises"] = lifts.map { lift in
                ["ex": lift.0, "sets": (1...3).map { ["done": true, "w": lift.1, "r": 8, "rir": 2, "at": start + Double($0) * 180_000] as [String: Any] }] as [String: Any]
            }
            return value
        }
        var sessions: [String: Any] = [:]
        for week in 1...6 {
            let load = Double(6 - week) * 2.5
            for (offset, routine, lifts) in [
                (0, "A", [("bench", 40 + load), ("lat_pd", 45 + load)]),
                (2, "B", [("squat", 60 + load), ("leg_curl", 30 + load)]),
                (4, "C", [("db_ohp", 14 + load), ("cs_row", 40 + load)])
            ] as [(Int, String, [(String, Double)])] {
                let id = "seed-\(week)-\(routine)"
                sessions[id] = session(id, daysAgo: week * 7 - offset, routine: routine, lifts: lifts)
            }
        }
        sessions["seed-active"] = session("seed-active", daysAgo: 0, routine: "A", active: true, lifts: [("bench", 60), ("lat_pd", 62.5)])
        // The program starts 44 days ago, so today is always the third day of its week.
        for day in 0..<earlierThisWeek {
            let id = "seed-week-\(day)"
            sessions[id] = session(id, daysAgo: day + 1, routine: "B", lifts: [("db_ohp", 26)])
        }
        var weights: [String: Any] = [:]
        for day in stride(from: 1, through: 28, by: 3) { weights[formatter.string(from: date(day))] = ["date": formatter.string(from: date(day)), "kg": 80 + Double(day) / 10] }
        // One mistyped weigh-in, old enough to stay out of the current averages.
        weights[formatter.string(from: date(34))] = ["date": formatter.string(from: date(34)), "kg": 89.5]
        for day in [31, 37] { weights[formatter.string(from: date(day))] = ["date": formatter.string(from: date(day)), "kg": 83.2] }
        var body: [String: Any] = [:]
        for (day, waist) in [(42, 90.0), (28, 88.5), (14, 87.5), (1, 86.0)] {
            body[formatter.string(from: date(day))] = ["date": formatter.string(from: date(day)), "waist": waist]
        }
        let backup: [String: Any] = ["app": "w26", "version": 1, "sessions": sessions, "weights": weights, "body": body,
            "settings": ["nativeProfile": ["equipment": "gym", "days": "3", "age": "30", "goal": goal, "liked": "Barbell Bench Press", "start": formatter.string(from: date(44))]]]
        return String(decoding: try JSONSerialization.data(withJSONObject: backup), as: UTF8.self)
    }
}

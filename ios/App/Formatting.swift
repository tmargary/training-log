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
    /// Minutes and seconds, such as `1:30`.
    func clock(_ seconds: Int) -> String { String(format: "%d:%02d", seconds / 60, seconds % 60) }
    var minuteUnit: String { text("min", "րոպե") }
    func minutes(_ value: Int) -> String { "\(value) \(minuteUnit)" }
    /// Hours and minutes, such as `2 h 3 min`.
    func duration(minutes value: Int) -> String {
        let hours = value / 60, rest = value % 60
        guard hours > 0 else { return minutes(value) }
        return "\(number(Double(hours))) \(text("h", "ժ"))" + (rest > 0 ? " " + minutes(rest) : "")
    }
    func seconds(_ value: Int) -> String { "\(value) \(text("s", "վ"))" }
    func sets(_ count: Int) -> String { "\(count) \(text(count == 1 ? "set" : "sets", "մոտեցում"))" }
    func exercises(_ count: Int) -> String { "\(count) \(text(count == 1 ? "exercise" : "exercises", "վարժություն"))" }
    func workouts(_ count: Int) -> String { "\(count) \(text(count == 1 ? "workout" : "workouts", "մարզում"))" }
    /// A position in Armenian text, such as `1-ին` or `2-րդ`.
    func ordinal(_ value: Int) -> String { value == 1 ? "1-ին" : "\(value)-րդ" }
    /// Sets and target range, such as `3 × 8–12`.
    func target(sets: Int, low: Double, high: Double) -> String { "\(sets) × \(number(low))" + (low == high ? "" : "–\(number(high))") }

    /// The same with the time of a hold or of cardio, and whether it is done once on each side.
    func target(sets: Int, low: Double, high: Double, measure: SetMeasure?, bothSides: Bool) -> String {
        guard let measure, measure.unit == .s else { return target(sets: sets, low: low, high: high) }
        let time = measure.time == .seconds ? target(sets: sets, low: low, high: high) + text(" s", " վ")
            : "\(sets) × \(measure.time.text(low))" + (low == high ? "" : "–" + measure.time.text(high)) + " " + minuteUnit
        return time + (bothSides ? text(", each side", ", ամեն կողմ") : "")
    }

    /// Readable form of a stored `yyyy-MM-dd` day. The year appears only when it is not the current one.
    func day(_ stored: String, now: Date = Date()) -> String {
        guard let date = MetricService.date(stored) else { return stored }
        let style = Date.FormatStyle(locale: locale).day().month(.abbreviated)
        return date.formatted(Calendar.current.isDate(date, equalTo: now, toGranularity: .year) ? style : style.year())
    }
}

extension SetStyle {
    /// The name to show next to a set. Standard sets need none.
    func label(_ language: TrainingLanguage) -> String? { self == .standard ? nil : name(language) }
}

extension Error {
    /// Text to show the user, in the app language when the error comes from the app itself.
    var userMessage: String { (self as? any BilingualError)?.message(.current) ?? localizedDescription }
}

extension PlannedExercise {
    /// Sets, repetitions or time, weight and effort on one line.
    func target(_ language: TrainingLanguage, measure: SetMeasure? = nil, bothSides: Bool = false) -> String {
        [language.target(sets: sets, low: low, high: high, measure: measure, bothSides: bothSides), load.map { language.kilograms($0) }, rir.map { "RIR \($0)" }].compactMap { $0 }.joined(separator: " · ")
    }

    /// Why this weight and these repetitions were suggested. Nil when there is nothing to add.
    func advice(_ language: TrainingLanguage) -> String? {
        switch reason {
        case "first": language.text("First time: choose a weight that leaves a few reps in reserve.", "Առաջին անգամ՝ ընտրիր քաշ, որով մի քանի կրկնություն դեռ կմնա պահուստում։")
        case "up": language.text("You reached the top of the range, so the weight goes up.", "Հասել ես կրկնությունների վերին սահմանին, ուստի քաշն ավելանում է։")
        case "reps": language.text("Same weight, one more rep per set.", "Նույն քաշով՝ մեկ կրկնություն ավելի յուրաքանչյուր մոտեցման մեջ։")
        case "hold": language.text("Last time was harder than planned, so repeat it.", "Նախորդ անգամ նախատեսվածից դժվար էր․ կրկնիր նույնը։")
        case "repeat": language.text("You fell just short last time. Try the same weight again.", "Նախորդ անգամ մի փոքր չհասար։ Կրկին փորձիր նույն քաշով։")
        case "reset": language.text("Two workouts below the range, so the weight goes down a little.", "Երկու մարզում միջակայքից ցածր էիր, ուստի քաշը մի փոքր նվազում է։")
        case "deload": language.text("Deload week: fewer sets, same weight.", "Թեթևացման շաբաթ՝ քիչ մոտեցում, նույն քաշը։")
        case "resume": language.text("After the deload: your earlier weight, from the bottom of the range.", "Թեթևացումից հետո՝ նախկին քաշը, կրկնությունների ստորին սահմանից։")
        case "harder": language.text("Lower for 3 seconds, or add weight.", "Իջեցրու 3 վայրկյանում կամ ավելացրու քաշը։")
        case "recover": language.text("Last sets were close to failure. Stay at the low end and reduce the weight if needed.", "Նախորդ մոտեցումները մոտ էին ուժասպառմանը։ Մնա ստորին սահմանին և անհրաժեշտության դեպքում նվազեցրու քաշը։")
        case "steady": language.text("Keep this weight until you reach the top of the range in two workouts in a row.", "Պահիր այս քաշը, մինչև երկու մարզում անընդմեջ հասնես վերին սահմանին։")
        default: nil
        }
    }
}

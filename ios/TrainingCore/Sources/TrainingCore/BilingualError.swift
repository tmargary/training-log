import Foundation

/// An error the app can explain in either language.
public protocol BilingualError: LocalizedError {
    func message(_ language: TrainingLanguage) -> String
}

public extension BilingualError {
    var errorDescription: String? { message(.en) }
}

extension WorkoutError: BilingualError {
    public func message(_ language: TrainingLanguage) -> String {
        switch self {
        case .finished: language.text("This workout is already finished.", "Այս մարզումն արդեն ավարտված է։")
        case .missingExercise: language.text("The exercise is no longer in this workout.", "Վարժությունն այլևս այս մարզման մեջ չէ։")
        case .missingSet: language.text("The set is no longer in this workout.", "Մոտեցումն այլևս այս մարզման մեջ չէ։")
        case .invalidWeight: language.text("Enter a nonnegative weight in kilograms (0 for bodyweight).", "Մուտքագրիր ոչ բացասական քաշ կիլոգրամներով (0՝ սեփական քաշի համար)։")
        case .invalidAmount: language.text("Enter a valid positive amount for the exercise.", "Մուտքագրիր վարժության համար ճիշտ դրական արժեք։")
        case .invalidRIR: language.text("Reps in reserve must be between 0 and 4.", "RIR-ը պետք է լինի 0-ից 4։")
        case .invalidLevel: language.text("The level, incline or speed must be between 0 and 100.", "Մակարդակը, թեքությունը կամ արագությունը պետք է լինի 0-ից 100։")
        case .emptyWorkout: language.text("A workout needs at least one logged set.", "Մարզումը պետք է ունենա առնվազն մեկ գրանցված մոտեցում։")
        case .activeWorkoutExists: language.text("Finish or resume the existing workout first.", "Նախ ավարտիր կամ շարունակիր ընթացիկ մարզումը։")
        case .duplicateRecord: language.text("The stored workout conflicts with an existing record.", "Պահված մարզումը հակասում է առկա գրառմանը։")
        case .invalidGrouping: language.text("Ungroup these exercises before creating another superset.", "Նոր սուպերսեթ ստեղծելուց առաջ բաժանիր այս վարժությունները։")
        case .invalidDrop: language.text("A drop set requires a repetition-based set.", "Drop-սեթը պահանջում է կրկնություններով մոտեցում։")
        case .notFinished: language.text("Only finished workouts can be edited from history.", "Պատմությունից կարելի է խմբագրել միայն ավարտված մարզումները։")
        case .futureDate: language.text("The workout cannot end in the future.", "Մարզումը չի կարող ավարտվել ապագայում։")
        }
    }
}

extension DataError: BilingualError {
    public func message(_ language: TrainingLanguage) -> String {
        switch self {
        case .invalid(let detail):
            language.text("Invalid or unsupported value: \(detail). Nothing was saved.", "Սխալ կամ չաջակցվող արժեք՝ \(Self.armenian(detail))։ Ոչինչ չի պահպանվել։")
        case .conflict(let path):
            language.text("Different data already exists at \(path). Nothing was overwritten.", "\(path) հասցեում արդեն կան այլ տվյալներ։ Ոչինչ չի վերագրվել։")
        case .changedSincePreview:
            language.text("Data changed in the meantime. Please try again.", "Տվյալներն այդ ընթացքում փոխվել են։ Փորձիր կրկին։")
        case .cannotUndo:
            language.text("Data changed after this import. Export a backup before making further changes.", "Տվյալները փոխվել են այս ներմուծումից հետո։ Հետագա փոփոխություններից առաջ արտահանիր պահուստ։")
        }
    }

    /// Values people type have names. Paths inside imported files are shown as they are.
    private static func armenian(_ detail: String) -> String {
        if let field = MetricKind.allCases.flatMap(\.fields).first(where: { $0.en == detail }) { return field.hy }
        return details[detail] ?? detail
    }
    private static let details = [
        "file size (maximum 50 MB)": "ֆայլի չափը (առավելագույնը 50 ՄԲ)",
        "app (use a standard web JSON backup or a native backup)": "ֆայլի տեսակը (օգտագործիր վեբ կամ այս հավելվածի JSON պահուստը)",
        "notes (maximum 4000 characters)": "նշումները (առավելագույնը 4000 նիշ)",
        "weight step (0–20 kg)": "քաշի քայլը (0–20 կգ)",
        "bar weight (5–40 kg)": "ձողի քաշը (5–40 կգ)",
        "body weight (30–250 kg)": "մարմնի քաշը (30–250 կգ)",
        "sleep (0–24 hours)": "քունը (0–24 ժամ)",
        "rest (15–600 seconds)": "հանգիստը (15–600 վայրկյան)",
        "exercise name": "վարժության անունը",
        "media URL (use https)": "մեդիայի հղումը (օգտագործիր https)",
        "measurement (enter at least one value)": "չափումը (մուտքագրիր առնվազն մեկ արժեք)",
        "available time (10–180 minutes)": "հասանելի ժամանակը (10–180 րոպե)"
    ]
}

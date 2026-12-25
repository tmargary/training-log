import SwiftUI
import TrainingCore

/// A workout asked for in one's own words. It shows what was understood, and the plan below follows it.
struct WorkoutRequestCard: View {
    @Bindable var model: PlanningViewModel
    let language: TrainingLanguage
    @State private var text = ""
    @State private var isReading = false
    @State private var problem: String?

    private var request: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(language.text("Ask for a workout", "Խնդրիր մարզում")).font(.headline)
            HStack(spacing: 10) {
                TextField(language.text("Chest-focused full body, 60 minutes", "Գրիր անգլերեն"), text: $text, axis: .vertical)
                    .lineLimit(1...3).textFieldStyle(.roundedBorder).closesKeyboardOnTapOutside().accessibilityIdentifier("workout-request")
                if isReading { ProgressView().frame(width: 44, height: 44) }
                else {
                    Button(language.text("Create", "Ստեղծել"), systemImage: "arrow.up.circle.fill") { Task { await create() } }
                        .labelStyle(.iconOnly).font(.title).frame(minWidth: 44, minHeight: 44)
                        .disabled(request.isEmpty).accessibilityIdentifier("create-requested-workout")
                }
            }
            if let understood = model.request {
                HStack(alignment: .firstTextBaseline) {
                    Text(summary(understood)).font(.subheadline.weight(.semibold)).accessibilityIdentifier("understood-request")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button(language.text("Clear", "Մաքրել")) { model.clearRequest() }.font(.subheadline).frame(minHeight: 44)
                        .accessibilityIdentifier("clear-request")
                }
            }
            // A narrow request can run out of exercises before the time does.
            if model.request != nil, !model.isUpdating, let plan = model.suggestion, model.checkIn.minutes - plan.minutes > 10 {
                Text(language.text("Your library has only enough for this to fill ", "Այս պայմաններով վարժությունները բավարարում են միայն՝ ") + language.minutes(plan.minutes) + language.text(".", "։"))
                    .font(.subheadline).foregroundStyle(Color.caution)
            }
            if let problem { Text(problem).font(.subheadline).foregroundStyle(Color.caution) }
            else if model.request == nil {
                Text(language.text("Say the time, muscles, equipment or how you feel. English only; it stays on your phone.",
                                   "Նշիր ժամանակը, մկանները, սարքավորումները կամ ինքնազգացողությունդ։ Միայն անգլերեն. տվյալները մնում են հեռախոսում։"))
                    .font(.caption).foregroundStyle(Color.secondaryText)
            }
        }
        .card()
        .sensoryFeedback(.success, trigger: model.request) { _, new in new != nil }
    }

    private func create() async {
        isReading = true
        problem = nil
        defer { isReading = false }
        do {
            let found = try await WorkoutRequestReader.read(request)
            if found.isEmpty {
                problem = language.text("No time, muscles or equipment found in that.", "Ժամանակ, մկան կամ սարքավորում չգտնվեց։")
            } else {
                model.apply(found)
            }
        } catch let failure as WorkoutRequestReader.Failure {
            problem = switch failure {
            case .deviceNotSupported: language.text("This iPhone does not support Apple Intelligence.", "Այս iPhone-ը չի աջակցում Apple Intelligence-ը։")
            case .turnedOff: language.text("Turn on Apple Intelligence in Settings.", "Միացրու Apple Intelligence-ը Կարգավորումներում։")
            case .notReady: language.text("The model is still downloading. Try again later.", "Մոդելը դեռ ներբեռնվում է։ Փորձիր ավելի ուշ։")
            }
        } catch {
            problem = language.text("That could not be read. Try other words, in English.", "Չհաջողվեց կարդալ։ Փորձիր այլ բառերով, անգլերեն։")
        }
    }

    private func summary(_ request: WorkoutRequest) -> String {
        func names(_ groups: [TrainingPreferences.Priority]) -> String { groups.map { $0.title(language) }.joined(separator: ", ") }
        var parts = [language.minutes(model.checkIn.minutes)]
        if !request.focus.isEmpty {
            parts.append((request.onlyFocus ? language.text("Only ", "Միայն՝ ") : language.text("First: ", "Առաջինը՝ ")) + names(request.focus))
        }
        if !request.skipped.isEmpty { parts.append(language.text("Without ", "Առանց՝ ") + names(request.skipped)) }
        if request.sparesLowerBack { parts.append(language.text("Spare the lower back", "Խնայել գոտկատեղը")) }
        if request.gear == "dumbbells" { parts.append(language.text("Dumbbells", "Հանտելներ")) }
        if request.gear == "bodyweight" { parts.append(language.text("No equipment", "Առանց սարքավորումների")) }
        if request.energy == "low" { parts.append(language.text("Easy", "Թեթև")) }
        if request.energy == "high" { parts.append(language.text("Hard", "Ծանր")) }
        return parts.joined(separator: " · ")
    }
}

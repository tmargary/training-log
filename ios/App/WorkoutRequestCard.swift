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
            if model.request != nil {
                HStack(alignment: .firstTextBaseline) {
                    Text(summary).font(.subheadline.weight(.semibold)).accessibilityIdentifier("understood-request")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button(language.text("Clear", "Մաքրել")) { model.clearRequest() }.font(.subheadline).frame(minHeight: 44)
                        .accessibilityIdentifier("clear-request")
                }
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
        } catch let failure as OnDeviceModel.Failure {
            problem = failure.message(language)
        } catch {
            problem = language.text("That could not be read. Try other words, in English.", "Չհաջողվեց կարդալ։ Փորձիր այլ բառերով, անգլերեն։")
        }
    }

    /// Read from the choices themselves, so it stays true when they are changed by hand afterwards.
    private var summary: String {
        func names(_ groups: [TrainingPreferences.Priority]) -> String { groups.map { $0.title(language) }.joined(separator: ", ") }
        let today = model.checkIn, skip = Set(today.skip ?? [])
        let skipped = TrainingPreferences.Priority.allCases.filter { skip.isSuperset(of: $0.muscles) }
        var parts = [language.minutes(today.minutes)]
        if !model.focus.isEmpty {
            parts.append((today.onlyTargets == true ? language.text("Only ", "Միայն՝ ") : language.text("First: ", "Առաջինը՝ ")) + names(model.focus))
        }
        if !skipped.isEmpty { parts.append(language.text("Without ", "Առանց՝ ") + names(skipped)) }
        if skip.contains("lowerBack") { parts.append(language.text("Spare the lower back", "Խնայել գոտկատեղը")) }
        if today.gear == "dumbbells" { parts.append(language.text("Dumbbells", "Հանտելներ")) }
        if today.gear == "bodyweight" { parts.append(language.text("No equipment", "Առանց սարքավորումների")) }
        if today.energy == "low" { parts.append(language.text("Easy", "Թեթև")) }
        if today.energy == "high" { parts.append(language.text("Hard", "Ծանր")) }
        return parts.joined(separator: " · ")
    }
}

import SwiftUI
import TrainingCore

/// The research summary the AI creator follows. It can be rewritten, and put back as it was.
struct CoachingRulesView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var text = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section {
                TextEditor(text: $text).frame(minHeight: 280).accessibilityIdentifier("coaching-rules")
                    .onChange(of: text) { if text.count > AIWorkout.rulesLimit { text = String(text.prefix(AIWorkout.rulesLimit)) } }
            } footer: {
                Text("\(text.count) / \(AIWorkout.rulesLimit)\n" + language.text("The AI follows this when it builds a session. Keep it short and in English. The algorithm has its own fixed rules.",
                                                                                "ԱԲ-ն հետևում է այս տեքստին մարզում կազմելիս։ Գրիր կարճ և անգլերեն։ Ալգորիթմն ունի իր հաստատուն կանոնները։"))
            }
            Section {
                Button(language.text("Restore the research summary", "Վերականգնել հետազոտության ամփոփումը")) { text = AIWorkout.defaultRules }
                    .disabled(text == AIWorkout.defaultRules)
            }
        }
        .closesKeyboardOnTapOutside()
        .navigationTitle(language.text("AI coaching rules", "ԱԲ մարզչի կանոններ")).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button(language.text("Save", "Պահպանել")) { if store.updateData({ $0.coachingRules = text }) { dismiss() } }
                .disabled(text == store.data.coachingRules).accessibilityIdentifier("save-coaching-rules")
        }
        .onAppear { text = store.data.coachingRules }
    }
}

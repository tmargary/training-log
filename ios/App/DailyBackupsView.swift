import SwiftUI
import TrainingCore

/// The automatic backups on this iPhone, each of which can replace the current data.
struct DailyBackupsView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var files: [DailyBackups.File] = []
    @State private var restoring: DailyBackups.File?
    @State private var restored: String?

    var body: some View {
        List {
            Section {
                if files.isEmpty { Text(language.text("The first backup is saved after you log something.", "Առաջին պահուստը կստեղծվի, երբ որևէ բան գրանցես։")).foregroundStyle(Color.secondaryText) }
                ForEach(files) { file in
                    Button { restoring = file } label: {
                        HStack {
                            Text(language.day(file.day)).foregroundStyle(Color.primary)
                            Spacer()
                            Text(language.text("Restore", "Վերականգնել"))
                        }
                    }.accessibilityIdentifier("daily-backup")
                }
            } footer: {
                Text(language.text("Saved automatically every day you use the app. The last \(DailyBackups.kept) are kept in Files → On My iPhone → Training Log. Deleting the app deletes them too, so copy one elsewhere from time to time.",
                                   "Ինքնաբերաբար պահվում է ամեն օր, երբ օգտագործում ես հավելվածը։ Վերջին \(DailyBackups.kept) պահուստները Files → On My iPhone → Training Log պանակում են։ Հավելվածը ջնջելիս դրանք նույնպես կջնջվեն, ուստի երբեմն պատճենիր մեկն այլ տեղ։"))
            }
            if let restored { Section { Text(restored) } }
        }
        .navigationTitle(language.text("Daily backups", "Ամենօրյա պահուստներ"))
        .task(id: store.data) { load() }
        .sensoryFeedback(.success, trigger: restored) { _, new in new != nil }
        .confirmationDialog(language.text("Replace all data with this backup?", "Փոխարինե՞լ բոլոր տվյալներն այս պահուստով"),
                            isPresented: Binding(get: { restoring != nil }, set: { if !$0 { restoring = nil } }), titleVisibility: .visible, presenting: restoring) { file in
            Button(language.text("Restore", "Վերականգնել"), role: .destructive) { restore(file) }.accessibilityIdentifier("restore-confirm")
        } message: { file in
            Text(language.text("Everything goes back to how it was on \(language.day(file.day)). You can undo this until your next change.",
                               "Ամեն ինչ կվերադառնա \(language.day(file.day)) վիճակին։ Կարող ես հետարկել մինչև հաջորդ փոփոխությունը։"))
        }
    }

    private func load() {
        do { files = try DailyBackups.current.files() } catch { store.errorMessage = error.userMessage }
    }

    private func restore(_ file: DailyBackups.File) {
        do {
            if store.importData(try store.previewReplacement(Data(contentsOf: file.url))) {
                restored = language.text("Restored from \(language.day(file.day)).", "Վերականգնված է՝ \(language.day(file.day))։")
            }
        } catch { store.errorMessage = error.userMessage }
    }
}

import SwiftUI
import TrainingCore
import UniformTypeIdentifiers

/// The automatic backups in the app and in the chosen folder, each of which can replace the current data.
struct DailyBackupsView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var files: [DailyBackups.File] = []
    @State private var folder = BackupFolder.current
    @State private var folderName: String?
    @State private var folderFiles: [DailyBackups.File] = []
    @State private var folderError: String?
    @State private var choosing = false
    @State private var restoring: Selection?
    @State private var restored: String?

    nonisolated private struct Selection: Sendable { let file: DailyBackups.File; let folder: BackupFolder? }

    var body: some View {
        List {
            if let restored { Section { Label(restored, systemImage: "checkmark.circle.fill").foregroundStyle(Color.success) } }
            folderSection
            Section {
                if files.isEmpty { Text(language.text("The first backup is saved after you log something.", "Առաջին պահուստը կստեղծվի, երբ որևէ բան գրանցես։")).foregroundStyle(Color.secondaryText) }
                ForEach(files) { row($0, in: nil, identifier: "daily-backup") }
            } header: {
                Text(language.text("In the app", "Հավելվածում"))
            } footer: {
                Text(language.text("Saved automatically every day you use the app. The last \(DailyBackups.kept) are kept in Files → On My iPhone → Training Log. These are deleted together with the app.",
                                   "Ինքնաբերաբար պահվում է ամեն օր, երբ օգտագործում ես հավելվածը։ Վերջին \(DailyBackups.kept) պահուստները Files → On My iPhone → Training Log պանակում են։ Դրանք կջնջվեն հավելվածի հետ։"))
            }
        }
        .navigationTitle(language.text("Daily backups", "Ամենօրյա պահուստներ"))
        .navigationBarTitleDisplayMode(.inline)
        .task(id: store.data) { await load() }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.folder]) { choose($0) }
        .sensoryFeedback(.success, trigger: restored) { _, new in new != nil }
        .confirmationDialog(language.text("Replace all data with this backup?", "Փոխարինե՞լ բոլոր տվյալներն այս պահուստով"),
                            isPresented: Binding(get: { restoring != nil }, set: { if !$0 { restoring = nil } }), titleVisibility: .visible, presenting: restoring) { selection in
            Button(language.text("Restore", "Վերականգնել"), role: .destructive) { Task { await restore(selection) } }.accessibilityIdentifier("restore-confirm")
        } message: { selection in
            Text(language.text("Everything goes back to how it was on \(language.day(selection.file.day)). You can undo this until your next change.",
                               "Ամեն ինչ կվերադառնա \(language.day(selection.file.day)) վիճակին։ Կարող ես հետարկել մինչև հաջորդ փոփոխությունը։"))
        }
    }

    private var folderSection: some View {
        Section {
            if let folder {
                LabeledContent(language.text("Folder", "Պանակ"), value: folderName ?? "—")
                if let folderError { Text(folderError).foregroundStyle(Color.caution) }
                ForEach(folderFiles) { row($0, in: folder, identifier: "folder-backup") }
                Button(language.text("Choose another folder", "Ընտրել այլ պանակ")) { choosing = true }
                Button(language.text("Stop copying", "Դադարեցնել պատճենումը"), role: .destructive) { BackupFolder.current = nil; self.folder = nil }
            } else {
                Button(language.text("Choose a folder", "Ընտրել պանակ"), systemImage: "folder.badge.plus") { choosing = true }.accessibilityIdentifier("choose-backup-folder")
                if let folderError { Text(folderError).foregroundStyle(Color.caution) }
            }
        } header: {
            Text(language.text("Kept when the app is deleted", "Պահպանվում է հավելվածը ջնջելիս"))
        } footer: {
            Text(folder == nil
                ? language.text("Each daily backup is also copied to a folder you choose, best in iCloud Drive. After reinstalling, choose the same folder to see and restore your backups.",
                                "Ամեն օրվա պահուստը կպատճենվի նաև քո ընտրած պանակում, լավագույնը՝ iCloud Drive-ում։ Նորից տեղադրելուց հետո ընտրիր նույն պանակը՝ պահուստները վերականգնելու համար։")
                : language.text("Deleting the app does not touch these files. Turning copying off keeps them too.",
                                "Հավելվածը ջնջելիս այս ֆայլերը մնում են։ Դրանք մնում են նաև պատճենումը դադարեցնելիս։"))
        }
    }

    private func row(_ file: DailyBackups.File, in folder: BackupFolder?, identifier: String) -> some View {
        Button { restoring = Selection(file: file, folder: folder) } label: {
            HStack {
                Text(language.day(file.day) + (file.copy.map { " · " + language.text("earlier copy", "ավելի վաղ պատճեն") + ($0 > 1 ? " \($0)" : "") } ?? "")).foregroundStyle(Color.primary)
                Spacer()
                Text(language.text("Restore", "Վերականգնել"))
            }
        }.accessibilityIdentifier(identifier)
    }

    private func load() async {
        do { files = try DailyBackups.current.files() } catch { store.errorMessage = error.userMessage }
        guard let folder else { return }
        do {
            (folderName, folderFiles) = try await inBackground { (try folder.name(), try folder.files()) }
            folderError = nil
        } catch { folderError = error.userMessage }
    }

    private func choose(_ result: Result<URL, any Error>) {
        Task {
            do {
                let chosen = try BackupFolder(choosing: result.get()), data = store.data
                try await inBackground { try chosen.connect(); try chosen.save(data) }
                BackupFolder.current = chosen
                folder = chosen
                await load()
            } catch { folderError = error.userMessage }
        }
    }

    private func restore(_ selection: Selection) async {
        do {
            let bytes = try await inBackground { try selection.folder?.read(selection.file) ?? Data(contentsOf: selection.file.url) }
            if store.importData(try store.previewReplacement(bytes)) {
                restored = language.text("Restored from \(language.day(selection.file.day)).", "Վերականգնված է՝ \(language.day(selection.file.day))։")
            }
        } catch { store.errorMessage = error.userMessage }
    }
}

import SwiftUI
import TrainingCore

@MainActor
struct SettingsView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @Binding var languageCode: String
    @AppStorage(WorkoutPreference.keepsScreenOn) private var keepsScreenOn = true
    @AppStorage(WorkoutPreference.showsLiveActivity) private var showsLiveActivity = true
    @AppStorage(WorkoutPreference.playsSound) private var playsSound = true
    @AppStorage(DailyBackupSaver.errorKey) private var backupProblem: String?
    @Environment(\.scenePhase) private var phase
    private var timer: RestTimerController { WorkoutSessionModel.shared.timer }
    private var liveActivity: LiveActivityController { WorkoutSessionModel.shared.activity }

    var body: some View {
        Form {
            Section(language.text("Training", "Մարզում")) {
                NavigationLink { TrainingPreferencesView(store: store, language: language) } label: {
                    IconLabel(language.text("Training preferences", "Մարզման նախընտրություններ"), systemImage: "slider.horizontal.3")
                }
                NavigationLink { CoachingRulesView(store: store, language: language) } label: {
                    IconLabel(language.text("AI coaching rules", "ԱԲ մարզչի կանոններ"), systemImage: "sparkles")
                }
            }
            Section {
                Toggle(isOn: $showsLiveActivity) { IconLabel(language.text("Show on Lock Screen", "Ցուցադրել կողպէկրանին"), systemImage: "lock.iphone") }
                if showsLiveActivity, liveActivity.status != .idle { LiveActivityStatusRow(model: .shared, language: language) }
                Toggle(isOn: $keepsScreenOn) { IconLabel(language.text("Keep screen on", "Էկրանը միացված պահել"), systemImage: "sun.max.fill") }
                Toggle(isOn: $playsSound) { IconLabel(language.text("Sounds", "Ձայներ"), systemImage: "speaker.wave.2.fill") }
                Button(language.text("Test the alert", "Փորձարկել ծանուցումը")) { Task { await timer.testAlert() } }.accessibilityIdentifier("test-alert")
                if let error = timer.notificationError { Text(error).font(.footnote).foregroundStyle(Color.secondaryText) }
            } header: {
                Text(language.text("During a workout", "Մարզման ընթացքում"))
            } footer: {
                Text(language.text("The Lock Screen shows the next set and the rest timer, with buttons to log the set or change the rest.",
                                   "Կողպէկրանին երևում են հաջորդ մոտեցումն ու հանգստի ժամանակաչափը՝ մոտեցումը գրանցելու և հանգիստը փոխելու կոճակներով։"))
            }
            Section {
                NavigationLink { BackupView(store: store, language: language) } label: {
                    IconLabel(language.text("Data & backups", "Տվյալներ և պահուստներ"), systemImage: "externaldrive.fill")
                }
            } footer: {
                if let backupProblem {
                    Text(language.text("The last daily backup failed: ", "Վերջին ամենօրյա պահուստը չստացվեց՝ ") + backupProblem).foregroundStyle(.red).accessibilityIdentifier("backup-problem")
                } else {
                    Text(language.text("Your data is on this iPhone and backed up daily.", "Տվյալներդ այս iPhone-ում են՝ ամենօրյա պահուստով։"))
                }
            }
            Section(language.text("Language", "Լեզու")) {
                ForEach(TrainingLanguage.allCases, id: \.rawValue) { option in
                    Button { languageCode = option.rawValue } label: {
                        HStack {
                            Text(option == .en ? "English" : "Հայերեն").foregroundStyle(Color.primary)
                            Spacer()
                            if languageCode == option.rawValue { Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Color.brand) }
                        }.contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("language-" + option.rawValue)
                    .accessibilityAddTraits(languageCode == option.rawValue ? .isSelected : [])
                }
            }
            HealthSettingsSection(store: store, language: language)
        }
        .navigationTitle(language.text("Settings", "Կարգավորումներ")).compactLargeTitle()
        .onAppear { liveActivity.checkPermission() }
        // Coming back from the iPhone's settings.
        .onChange(of: phase) { if phase == .active { liveActivity.checkPermission() } }
    }
}

/// A row title with its symbol on a tinted tile.
struct IconLabel: View {
    let title: String
    let systemImage: String

    init(_ title: String, systemImage: String) {
        self.title = title
        self.systemImage = systemImage
    }

    var body: some View {
        HStack(spacing: 12) {
            IconTile(systemImage: systemImage)
            Text(title)
        }
    }
}

struct IconTile: View {
    let systemImage: String
    @ScaledMetric(relativeTo: .body) private var side = 32.0

    var body: some View {
        Image(systemName: systemImage).font(.subheadline.weight(.semibold)).foregroundStyle(Color.brand)
            .frame(width: side, height: side)
            .background(.mint.opacity(0.16), in: RoundedRectangle(cornerRadius: side / 4, style: .continuous))
            .accessibilityHidden(true)
    }
}

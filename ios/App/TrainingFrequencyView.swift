import SwiftUI
import TrainingCore

extension WorkoutStore {
    /// Workouts that started on one of the stored `yyyy-MM-dd` days.
    func workouts(on days: [String]) -> [WorkoutSession] { workouts.filter { days.contains(MetricService.day($0.startedAt)) } }
}

/// How many times each muscle was trained on each of the last seven days. Tapping a muscle shows its exercises.
struct TrainingFrequencyView: View {
    let store: WorkoutStore
    let dashboard: TrainingDashboard
    let language: TrainingLanguage
    @State private var selected: String?
    @State private var destination: TrainingDestination?
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        // Most trained first; the body order breaks ties, so rows stay in place between refreshes.
        let muscles = MuscleNames.order.enumerated()
            .sorted { (-dashboard.credits[$0.element, default: 0], $0.offset) < (-dashboard.credits[$1.element, default: 0], $1.offset) }.map(\.element)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0, pinnedViews: .sectionHeaders) {
                Text(explanation)
                    .font(.footnote).foregroundStyle(Color.secondaryText).padding(.horizontal, 12).padding(.bottom, 8)
                Section {
                    VStack(spacing: 0) {
                        ForEach(muscles, id: \.self) { muscle in
                            if muscle != muscles.first { Divider() }
                            row(muscle)
                            if selected == muscle { detail(muscle).transition(.opacity) }
                        }
                    }
                    .background(Color.cardSurface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                } header: {
                    line { Color.clear.frame(height: 0) } cells: { FrequencyDays(days: dashboard.days, today: dashboard.end, language: language) }
                        .padding(.vertical, 6).background(Color.screen)
                }
            }
            .padding(16)
            .motion(Motion.enter, value: selected)
        }
        .background(Color.screen)
        .sensoryFeedback(.selection, trigger: selected)
        .navigationTitle(language.text("Training frequency", "Մարզման հաճախականություն")).navigationBarTitleDisplayMode(.inline)
        .opensTraining($destination, store: store, language: language)
    }

    private var explanation: String {
        let days = dashboard.days
        let counting = language.text("Each workout that mainly trains a muscle counts 1, one that assists it \(language.number(0.5)). The goal is 2 in 7 days.",
                                     "Մկանը հիմնականում մարզող ամեն մարզում հաշվվում է 1, օժանդակողը՝ \(language.number(0.5))։ Նպատակը՝ 2 անգամ 7 օրում։")
        guard days.count > 7 else { return counting }
        let first = language.day(days[0])
        return counting + " " + language.text("\(first) still counts until 7 full days have passed.", "\(first)-ը դեռ հաշվվում է, մինչև լրանա 7 օրը։")
    }

    /// The names' column and the days' columns, which line up between the header and the rows. Large text puts the days below the name.
    private func line<Name: View, Cells: View>(@ViewBuilder name: () -> Name, @ViewBuilder cells: () -> Cells) -> some View {
        let isLarge = textSize.isAccessibilitySize
        let layout = isLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            name().frame(maxWidth: .infinity, alignment: .leading)
            cells().frame(width: isLarge ? nil : 212)
        }.padding(.horizontal, 12)
    }

    private func row(_ muscle: String) -> some View {
        let credit = dashboard.credits[muscle, default: 0]
        return Button { selected = selected == muscle ? nil : muscle } label: {
            line {
                VStack(alignment: .leading, spacing: 1) {
                    let name = MuscleNames.name(muscle, language)
                    // A line for each word at most, so a long word shrinks instead of breaking.
                    Text(name).font(.subheadline.weight(.medium)).foregroundStyle(Color.primary)
                        .lineLimit(name.split(separator: " ").count).minimumScaleFactor(0.7).multilineTextAlignment(.leading)
                    Text(language.number(credit) + " / 2").font(.caption).monospacedDigit().foregroundStyle(credit >= 2 ? Color.brand : .secondaryText)
                }
            } cells: { FrequencyCells(dashboard: dashboard, muscle: muscle, language: language) }
                .padding(.vertical, 8).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(MuscleNames.name(muscle, language))
        .accessibilityValue(dashboard.frequency(of: muscle, language))
        .accessibilityAddTraits(selected == muscle ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("frequency-" + muscle)
    }

    private func detail(_ muscle: String) -> some View {
        MuscleWorkList(store: store, muscle: muscle, work: store.work(on: muscle, in: store.workouts(on: dashboard.days)), isWeek: true,
                       language: language, destination: $destination)
            .padding(.horizontal, 12).padding(.top, 4).padding(.bottom, 8)
    }
}

/// The last seven days of one muscle.
struct MuscleWeek: View {
    let dashboard: TrainingDashboard
    let muscle: String
    let language: TrainingLanguage

    var body: some View {
        VStack(spacing: 4) {
            FrequencyDays(days: dashboard.days, today: dashboard.end, language: language)
            FrequencyCells(dashboard: dashboard, muscle: muscle, language: language)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(language.text("Past 7 days", "Վերջին 7 օրը"))
        .accessibilityValue(dashboard.frequency(of: muscle, language))
        .accessibilityIdentifier("muscle-week")
    }
}

/// Weekday and date above each column.
private struct FrequencyDays: View {
    let days: [String]
    let today: String
    let language: TrainingLanguage

    var body: some View {
        HStack(spacing: 3) {
            ForEach(days, id: \.self) { day in
                let date = MetricService.date(day) ?? .distantPast
                VStack(spacing: 0) {
                    Text(date, format: Date.FormatStyle(locale: language.locale).weekday(.abbreviated))
                    Text(date, format: Date.FormatStyle(locale: language.locale).day()).fontWeight(.semibold).monospacedDigit()
                }
                .font(.caption2).lineLimit(1).minimumScaleFactor(0.6)
                .foregroundStyle(day == today ? Color.brand : .secondaryText).frame(maxWidth: .infinity)
            }
        }.accessibilityHidden(true)
    }
}

/// One square a day, with how many times the muscle was trained and the colours of the body map.
private struct FrequencyCells: View {
    let dashboard: TrainingDashboard
    let muscle: String
    let language: TrainingLanguage
    @ScaledMetric(relativeTo: .caption2) private var height = 28.0

    var body: some View {
        HStack(spacing: 3) {
            ForEach(dashboard.days, id: \.self) { day in
                let count = dashboard.daily[day]?[muscle] ?? 0
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(count >= 1 ? Color.mint : count > 0 ? .orange : .secondary.opacity(0.12))
                    .frame(height: height)
                    .overlay {
                        if count > 0 {
                            Text(language.number(count)).font(.caption2.bold()).monospacedDigit().foregroundStyle(.black).lineLimit(1).minimumScaleFactor(0.6)
                        }
                    }
            }
        }.accessibilityHidden(true)
    }
}

private extension TrainingDashboard {
    /// The total and the training days in words, such as `1.5 / 2, 21 Dec: 1, 23 Dec: 0.5`.
    func frequency(of muscle: String, _ language: TrainingLanguage) -> String {
        let trained = days.compactMap { day in daily[day]?[muscle].map { language.day(day) + ": " + language.number($0) } }
        return ([language.number(credits[muscle, default: 0]) + " / 2"] + trained).joined(separator: ", ")
    }
}

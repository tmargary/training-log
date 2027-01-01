import SwiftUI
import TrainingCore

/// Opens the report, and names the month it starts with.
struct MonthlyReportLabel: View {
    let month: Date
    let language: TrainingLanguage

    var body: some View {
        HStack(spacing: 12) {
            IconTile(systemImage: "chart.bar.fill")
            VStack(alignment: .leading, spacing: 2) {
                Text(language.text("Monthly report", "Ամսվա հաշվետվություն"))
                Text(language.month(month)).font(.caption).foregroundStyle(Color.secondaryText)
            }
        }.accessibilityElement(children: .combine)
    }
}

/// A month in numbers: totals over the year, records, training days, muscles and the most used exercises, with a picture to share.
@MainActor
struct MonthlyReportView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    /// Nil until the user picks one: the last month with a workout is shown.
    @State private var picked: Date?
    @State private var report: MonthlyReport?
    @State private var picture: ReportPicture?
    @State private var measure = MonthlyReport.Measure.workouts
    /// The lists that are shown in full.
    @State private var open = Set<String>()
    @State private var destination: TrainingDestination?

    private struct Request: Equatable { let data: TrainingData; let month: Date?; let language: TrainingLanguage }

    var body: some View {
        let months = MonthlyReport.months(in: store.completed)
        let month = picked.flatMap { months.contains($0) ? $0 : nil } ?? MonthlyReport.latest(in: store.completed)
        ScrollView {
            if let month {
                VStack(alignment: .leading, spacing: 16) {
                    MonthHeader(months: months, current: month, language: language) { picked = $0 }.padding(.horizontal, 4)
                    if let report { content(report, months: months) } else { ProgressView().frame(maxWidth: .infinity) }
                }
                .padding(16)
                .motion(Motion.enter, value: open)
            }
        }
        .background(Color.screen)
        .overlay {
            if month == nil { ContentUnavailableView(language.text("No workouts yet", "Դեռ մարզումներ չկան"), systemImage: "chart.bar") }
        }
        .safeAreaBar(edge: .bottom) { if let picture, report?.totals.workouts ?? 0 > 0 { ShareReportButton(picture: picture, language: language) } }
        .sensoryFeedback(.selection, trigger: month)
        .navigationTitle(language.text("Monthly report", "Ամսվա հաշվետվություն")).navigationBarTitleDisplayMode(.inline)
        .opensTraining($destination, store: store, language: language)
        .task(id: Request(data: store.data, month: month, language: language)) { await refresh(month) }
    }

    private func refresh(_ month: Date?) async {
        guard let month else { report = nil; picture = nil; return }
        let workouts = store.completed, profiles = store.profiles, aliases = store.aliases
        let new = try? await inBackground { MonthlyReport(month: month, workouts: workouts, profiles: profiles, aliases: aliases) }
        guard !Task.isCancelled, let new else { return }
        report = new
        picture = ReportPicture(report: new, language: language, measure: store.measure)
    }

    @ViewBuilder
    private func content(_ report: MonthlyReport, months: [Date]) -> some View {
        totals(report, months: months)
        if report.totals.workouts > 0 {
            if !report.records.isEmpty { records(report) }
            TrainingDaysCard(report: report, language: language)
            if !report.muscles.isEmpty { muscles(report) }
            exercises(report)
            if report.comparedDays == nil { closing(report) }
        }
    }

    // MARK: Totals

    private func totals(_ report: MonthlyReport, months: [Date]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(measure.title(language)).font(.subheadline).foregroundStyle(Color.secondaryText)
                AdaptiveRow(alignment: .firstTextBaseline) {
                    let value = report.totals.value(measure)
                    Text(measure.text(value, language)).font(.system(.largeTitle, design: .rounded).bold()).lineLimit(1).minimumScaleFactor(0.6).rollingNumber(value)
                    ReportChange(report: report, measure: measure, language: language)
                }
            }.accessibilityElement(children: .combine).accessibilityIdentifier("report-total")
            YearBars(report: report, measure: measure, months: Set(months), language: language) { picked = $0 }
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(MonthlyReport.Measure.allCases, id: \.self) { item in
                        ChoiceChip(title: item.title(language), isSelected: item == measure) { measure = item }.accessibilityIdentifier("report-" + item.rawValue)
                    }
                }
            }.scrollIndicators(.hidden).scrollClipDisabled()
            Divider()
            ReportTotals(report: report, language: language)
            if let comparison = language.comparison(of: report) { Text(comparison).font(.caption).foregroundStyle(Color.secondaryText) }
        }.card()
    }

    // MARK: Records

    private func records(_ report: MonthlyReport) -> some View {
        let count = report.recordCount
        return VStack(alignment: .leading, spacing: 14) {
            title(language.text("Personal records", "Անձնական ռեկորդներ"), symbol: "trophy.fill", color: .recordGold,
                  detail: language.text("\(count) new \(count == 1 ? "record" : "records")", "\(count) նոր ռեկորդ"))
            ForEach(shown(report.records, in: "records")) { item in
                ExerciseButton(store: store, exercise: item.exercise, language: language, destination: $destination) {
                    ForEach(item.records, id: \.kind) { record in
                        ReportRecordLine(record: record, measure: store.measure(of: item.exercise), language: language)
                    }
                }
            }
            more(report.records.count, in: "records")
        }.card()
    }

    // MARK: Muscles

    private func muscles(_ report: MonthlyReport) -> some View {
        let order = MuscleNames.order.enumerated().filter { report.muscles[$0.element, default: 0] > 0 }
            .sorted { (-report.muscles[$0.element, default: 0], $0.offset) < (-report.muscles[$1.element, default: 0], $1.offset) }.map(\.element)
        let most = report.muscles.values.max() ?? 1
        return VStack(alignment: .leading, spacing: 14) {
            title(language.text("Muscles", "Մկաններ"), symbol: "figure.arms.open", color: .brand, detail: nil)
            RegionRadar(report: report, language: language)
            Text(language.text("Sets per muscle", "Մոտեցումներ ըստ մկանի")).font(.headline)
            ForEach(shown(order, in: "muscles"), id: \.self) { muscle in
                MuscleBar(name: MuscleNames.name(muscle, language), sets: report.muscles[muscle, default: 0], most: most, language: language)
            }
            more(order.count, in: "muscles")
            Text(language.text("A set counts half for a muscle that only assists.", "Օժանդակող մկանի համար մոտեցումը հաշվվում է կես։")).font(.caption).foregroundStyle(Color.secondaryText)
        }.card()
    }

    // MARK: Exercises

    private func exercises(_ report: MonthlyReport) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            title(language.text("Top exercises", "Ամենահաճախ արված վարժությունները"), symbol: "dumbbell.fill", color: .brand, detail: nil)
            ForEach(shown(report.exercises, in: "exercises")) { item in
                ExerciseButton(store: store, exercise: item.exercise, language: language, destination: $destination) {
                    Text(language.workouts(item.workouts) + " · " + language.sets(item.sets)).font(.subheadline).monospacedDigit().foregroundStyle(Color.secondaryText)
                }
            }
            more(report.exercises.count, in: "exercises")
        }.card()
    }

    private func closing(_ report: MonthlyReport) -> some View {
        let workouts = language.workouts(report.totals.workouts), time = language.duration(minutes: report.totals.minutes)
        return VStack(spacing: 6) {
            Text(language.text("Well done in \(language.monthName(report.month))! 👏", "Լավ ամիս էր։ 👏")).font(.title3.bold())
            Text(language.text("\(workouts), \(time). Show it to someone who trains with you.", "\(workouts), \(time)։ Ցույց տուր նրան, ում հետ մարզվում ես։"))
                .font(.subheadline).foregroundStyle(Color.secondaryText)
        }.multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.vertical, 12).accessibilityElement(children: .combine)
    }

    // MARK: Parts

    private func title(_ text: String, symbol: String, color: Color, detail: String?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: symbol).foregroundStyle(color).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(text).font(.headline)
                if let detail { Text(detail).font(.subheadline).foregroundStyle(Color.secondaryText) }
            }
        }.accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
    }

    private static let shownAtFirst = 3

    private func shown<Item>(_ items: [Item], in list: String) -> [Item] {
        // A button for a single row would take as much space as the row.
        open.contains(list) || items.count <= Self.shownAtFirst + 1 ? items : Array(items.prefix(Self.shownAtFirst))
    }

    @ViewBuilder
    private func more(_ count: Int, in list: String) -> some View {
        let hidden = count - Self.shownAtFirst
        if hidden > 1 {
            let isOpen = open.contains(list)
            Button { if isOpen { open.remove(list) } else { open.insert(list) } } label: {
                Text(isOpen ? language.text("Show fewer", "Ցույց տալ քիչ") : language.text("See \(hidden) more", "Ցույց տալ ևս \(hidden)-ը"))
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.brand).frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityIdentifier("report-more-" + list)
        }
    }
}

// MARK: - Words

extension TrainingLanguage {
    /// Such as `December 2026`.
    func month(_ date: Date) -> String { date.formatted(Date.FormatStyle(locale: locale).month(.wide).year()) }
    func monthName(_ date: Date) -> String { date.formatted(Date.FormatStyle(locale: locale).month(.wide)) }

    /// What the changes are measured against. Nil without a workout before.
    func comparison(of report: MonthlyReport) -> String? {
        guard report.before.workouts > 0, let previous = Calendar.current.date(byAdding: .month, value: -1, to: report.month) else { return nil }
        let name = monthName(previous)
        guard let days = report.comparedDays else { return text("Compared with \(name).", "Համեմատած՝ \(name)։") }
        return days == 1 ? text("Compared with the first day of \(name).", "Համեմատած՝ \(name), առաջին օրը։")
            : text("Compared with the first \(days) days of \(name).", "Համեմատած՝ \(name), առաջին \(days) օրը։")
    }
}

extension MonthlyReport.Measure {
    func title(_ language: TrainingLanguage) -> String {
        switch self {
        case .workouts: language.text("Workouts", "Մարզումներ")
        case .minutes: language.text("Duration", "Տևողություն")
        case .volume: language.text("Volume", "Ծավալ")
        case .sets: language.text("Sets", "Մոտեցումներ")
        }
    }

    func text(_ value: Double, _ language: TrainingLanguage) -> String {
        switch self {
        case .workouts, .sets: language.number(value, digits: 0)
        case .minutes: language.duration(minutes: Int(value))
        case .volume: language.kilograms(value, digits: 0)
        }
    }
}

extension MonthlyReport.Region {
    func name(_ language: TrainingLanguage) -> String {
        switch self {
        case .back: language.text("Back", "Մեջք")
        case .chest: language.text("Chest", "Կուրծք")
        case .core: language.text("Core", "Կորիզ")
        case .shoulders: language.text("Shoulders", "Ուսեր")
        case .arms: language.text("Arms", "Ձեռքեր")
        case .legs: language.text("Legs", "Ոտքեր")
        }
    }
}

extension MonthlyReport.Record {
    /// What was reached, such as `Weight: 65 kg`.
    func text(_ measure: SetMeasure, _ language: TrainingLanguage) -> String {
        let value: String
        switch kind {
        case .amount where measure.unit == .s || measure.unit == .m: value = measure.load(weight: nil, amount: now, language) ?? ""
        case .amount: value = language.number(now)
        case .estimate: value = language.kilograms(now, digits: 1)
        case .weight, .volume: value = language.kilograms(now)
        }
        let name = switch kind {
        case .weight: language.text("Weight", "Քաշ")
        case .estimate: language.text("Est. max", "Գնահատված առավելագույն")
        case .volume: language.text("Best set", "Լավագույն մոտեցում")
        case .amount: switch measure.unit {
            case .s: language.text("Longest", "Ամենաերկար")
            case .m: language.text("Farthest", "Ամենահեռու")
            case .reps, .side: language.text("Most reps", "Ամենաշատ կրկնություն")
            }
        }
        return [style.label(language), name + language.text(": ", "՝ ") + value].compactMap { $0 }.joined(separator: " · ")
    }

    /// How much more than before, such as `+5 kg`. Nil for times, which the line already makes long.
    func gain(_ measure: SetMeasure, _ language: TrainingLanguage) -> String? {
        switch kind {
        case .amount: measure.unit == .s || measure.unit == .m ? nil : language.number(now - before, signed: true)
        case .estimate: language.kilograms(now - before, digits: 1, signed: true)
        case .weight, .volume: language.kilograms(now - before, signed: true)
        }
    }
}

// MARK: - Cards

/// How a total changed since the month before.
private struct ReportChange: View {
    let report: MonthlyReport
    let measure: MonthlyReport.Measure
    let language: TrainingLanguage

    var body: some View {
        // Without a workout before there is nothing to compare with.
        if report.before.workouts > 0 {
            let change = report.totals.value(measure) - report.before.value(measure), size = measure.text(abs(change), language)
            HStack(spacing: 3) {
                Image(systemName: change > 0 ? "arrow.up" : change < 0 ? "arrow.down" : "equal").font(.caption2.bold())
                if change != 0 { Text(size).monospacedDigit() }
            }
            .font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
            .foregroundStyle(change > 0 ? Color.brand : .secondaryText)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(change > 0 ? language.text("\(size) more", "\(size) ավելի") : change < 0 ? language.text("\(size) less", "\(size) պակաս") : language.text("No change", "Առանց փոփոխության"))
        }
    }
}

/// The four totals, two in a row.
private struct ReportTotals: View {
    let report: MonthlyReport
    let language: TrainingLanguage
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .topLeading), count: textSize.isAccessibilitySize ? 1 : 2)
        LazyVGrid(columns: columns, alignment: .leading, spacing: 16) {
            ForEach(MonthlyReport.Measure.allCases, id: \.self) { measure in
                let value = report.totals.value(measure)
                VStack(alignment: .leading, spacing: 2) {
                    Text(measure.title(language)).font(.subheadline).foregroundStyle(Color.secondaryText)
                    Text(measure.text(value, language)).font(.system(.title2, design: .rounded).bold()).lineLimit(1).minimumScaleFactor(0.6).rollingNumber(value)
                    ReportChange(report: report, measure: measure, language: language)
                }.frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
            }
        }
    }
}

/// Twelve months side by side. Tapping one opens its report.
private struct YearBars: View {
    let report: MonthlyReport
    let measure: MonthlyReport.Measure
    /// The months that can be opened.
    let months: Set<Date>
    let language: TrainingLanguage
    let choose: (Date) -> Void
    private static let height = 120.0

    var body: some View {
        let most = max(1, report.year.map { $0.totals.value(measure) }.max() ?? 1)
        HStack(alignment: .bottom, spacing: 4) {
            ForEach(report.year) { month in
                let value = month.totals.value(measure), isShown = month.id == report.month
                Button { choose(month.id) } label: {
                    VStack(spacing: 6) {
                        UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4)
                            .fill(isShown ? Color.mint : Color.secondary.opacity(0.35))
                            .frame(maxWidth: 22).frame(height: max(3, value / most * Self.height))
                        Text(month.id, format: Date.FormatStyle(locale: language.locale).month(.narrow)).font(.caption2.weight(isShown ? .bold : .regular))
                            .foregroundStyle(isShown ? Color.primary : .secondaryText).lineLimit(1).minimumScaleFactor(0.5)
                    }
                    .frame(maxWidth: .infinity).frame(minHeight: Self.height + 20, alignment: .bottom).contentShape(Rectangle())
                }
                .buttonStyle(.plain).disabled(!months.contains(month.id))
                .accessibilityLabel(language.month(month.id)).accessibilityValue(measure.text(value, language))
                .accessibilityAddTraits(isShown ? .isSelected : []).accessibilityIdentifier("report-month")
            }
        }
        .motion(Motion.value, value: report)
        .motion(Motion.value, value: measure)
    }
}

private struct ReportRecordLine: View {
    let record: MonthlyReport.Record
    let measure: SetMeasure
    let language: TrainingLanguage

    var body: some View {
        // One text, so that large letters use the whole width and words stay whole.
        let gain = Text(record.gain(measure, language) ?? "").fontWeight(.semibold).foregroundStyle(Color.brand)
        Text("\(Text(record.text(measure, language)).foregroundStyle(Color.secondaryText)) \(gain)").font(.subheadline).monospacedDigit()
    }
}

/// The month as a calendar with its training days filled, under the weeks in a row.
private struct TrainingDaysCard: View {
    let report: MonthlyReport
    let language: TrainingLanguage
    @ScaledMetric(relativeTo: .callout) private var size = 36.0

    var body: some View {
        let weeks = report.streak, days = report.days.count
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "flame.fill").foregroundStyle(.orange).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(language.text("\(days) training \(days == 1 ? "day" : "days")", "\(days) մարզման օր")).font(.headline)
                    if weeks > 0 {
                        Text(language.text("\(weeks) \(weeks == 1 ? "week" : "weeks") in a row with a workout", "Անընդմեջ \(weeks) շաբաթ՝ մարզումներով"))
                            .font(.subheadline).foregroundStyle(Color.secondaryText)
                    }
                }
            }.accessibilityElement(children: .combine).accessibilityIdentifier("report-days")
            VStack(spacing: 6) {
                WeekdayNames(language: language)
                LazyVGrid(columns: HistoryCalendar.columns, spacing: 4) {
                    ForEach(Array(WorkoutHistory().grid(of: report.month).enumerated()), id: \.offset) { _, day in
                        if let day { cell(day) } else { Color.clear.frame(height: 1) }
                    }
                }
            }
            // Reading thirty numbers would tell less than the training days alone.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(language.month(report.month))
            .accessibilityValue(report.days.sorted().map { $0.formatted(Date.FormatStyle(locale: language.locale).day()) }.joined(separator: ", "))
        }.card()
    }

    private func cell(_ day: Date) -> some View {
        let isTrained = report.days.contains(day)
        return Text(day, format: .dateTime.day()).font(.callout.weight(isTrained ? .bold : .regular)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
            .foregroundStyle(isTrained ? Color.white : .secondaryText)
            .frame(maxWidth: .infinity, minHeight: size)
            .background { if isTrained { Circle().fill(Color.prominentFill) } }
    }
}

/// A muscle with its sets and how they compare with the most trained one.
private struct MuscleBar: View {
    let name: String
    let sets: Double
    let most: Double
    let language: TrainingLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(name).font(.subheadline)
                Spacer()
                Text(language.number(sets)).font(.subheadline.weight(.semibold)).monospacedDigit()
            }
            Capsule().fill(Color.secondary.opacity(0.16)).frame(height: 8)
                .overlay { GeometryReader { bar in Capsule().fill(Color.mint).frame(width: max(8, bar.size.width * sets / max(1, most))) } }
        }
        .accessibilityElement(children: .ignore).accessibilityLabel(name)
        .accessibilityValue(language.number(sets) + " " + language.text("sets", "մոտեցում")).accessibilityIdentifier("report-muscle")
    }
}

// MARK: - Radar

/// A closed line through one point on each axis. The first axis points up, the others follow clockwise.
private struct RadarShape: Shape {
    /// From 0 in the middle to 1 at the edge.
    let values: [Double]

    static func point(_ index: Int, of count: Int, at distance: CGFloat, from centre: CGPoint) -> CGPoint {
        let angle = Double(index) / Double(count) * 2 * .pi - .pi / 2
        return CGPoint(x: centre.x + CGFloat(cos(angle)) * distance, y: centre.y + CGFloat(sin(angle)) * distance)
    }

    func path(in rect: CGRect) -> Path {
        let centre = CGPoint(x: rect.midX, y: rect.midY), radius = min(rect.width, rect.height) / 2
        var path = Path()
        path.addLines(values.indices.map { Self.point($0, of: values.count, at: radius * values[$0], from: centre) })
        path.closeSubpath()
        return path
    }
}

/// How the sets spread over the body, this month in colour over the month before in grey.
struct RegionRadar: View {
    let report: MonthlyReport
    let language: TrainingLanguage
    private static let radius = 92.0

    var body: some View {
        let regions = MonthlyReport.Region.allCases
        let now = regions.map { report.regions[$0, default: 0] }, before = regions.map { report.regionsBefore[$0, default: 0] }
        let most = max(1, (now + before).max() ?? 1), hasBefore = before.contains { $0 > 0 }
        VStack(spacing: 10) {
            ZStack {
                ForEach(1..<5) { ring in
                    RadarShape(values: regions.map { _ in Double(ring) / 4 }).stroke(Color.secondary.opacity(0.25), lineWidth: 1)
                }
                if hasBefore {
                    let shape = RadarShape(values: before.map { $0 / most })
                    shape.fill(Color.secondary.opacity(0.2))
                    shape.stroke(Color.secondary.opacity(0.8), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                }
                let shape = RadarShape(values: now.map { $0 / most })
                shape.fill(Color.mint.opacity(0.35))
                shape.stroke(Color.mint, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            }
            .frame(width: Self.radius * 2, height: Self.radius * 2)
            .frame(maxWidth: .infinity).frame(height: Self.radius * 2 + 84)
            .overlay {
                GeometryReader { area in
                    let centre = CGPoint(x: area.size.width / 2, y: area.size.height / 2)
                    ForEach(regions.indices, id: \.self) { index in
                        let side = RadarShape.point(index, of: regions.count, at: 1, from: .zero)
                        let edge = RadarShape.point(index, of: regions.count, at: Self.radius, from: centre)
                        label(regions[index], sets: now[index]).position(x: edge.x + side.x * 42, y: edge.y + side.y * 22)
                    }
                }
            }
            // The place is fixed. The list below has the same numbers at every text size.
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .motion(Motion.value, value: report)
            if hasBefore, let previous = Calendar.current.date(byAdding: .month, value: -1, to: report.month) {
                HStack(spacing: 16) {
                    legend(.mint, language.monthName(report.month))
                    legend(.secondary, language.monthName(previous))
                }.font(.caption)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(language.text("Sets by body region", "Մոտեցումներ ըստ մարմնի մասերի"))
        .accessibilityValue(regions.indices.map { regions[$0].name(language) + ": " + language.number(now[$0]) }.joined(separator: ", "))
        .accessibilityIdentifier("report-radar")
    }

    private func label(_ region: MonthlyReport.Region, sets: Double) -> some View {
        VStack(spacing: 0) {
            Text(region.name(language)).font(.caption.weight(.semibold)).foregroundStyle(Color.primary)
            Text(language.number(sets)).font(.caption).monospacedDigit().foregroundStyle(Color.secondaryText)
        }.lineLimit(1).fixedSize()
    }

    private func legend(_ color: Color, _ title: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 9, height: 9)
            Text(title).foregroundStyle(Color.secondaryText)
        }
    }
}

// MARK: - Sharing

/// The report as one picture, drawn from the numbers alone: no name, no body weight.
struct ReportPicture: Transferable {
    let bytes: Data
    let name: String
    let preview: Image

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { $0.bytes }.suggestedFileName { $0.name }
    }

    @MainActor
    init?(report: MonthlyReport, language: TrainingLanguage, measure: @escaping (ExerciseDefinition) -> SetMeasure) {
        let renderer = ImageRenderer(content: ReportPoster(report: report, language: language, measure: measure).environment(\.locale, language.locale).environment(\.colorScheme, .dark))
        renderer.scale = 3
        renderer.isOpaque = true
        guard let image = renderer.uiImage, let bytes = image.pngData() else { return nil }
        self.bytes = bytes
        preview = Image(uiImage: image)
        name = "amoor-\(MetricService.day(report.month).prefix(7)).png"
    }
}

private struct ShareReportButton: View {
    let picture: ReportPicture
    let language: TrainingLanguage

    var body: some View {
        ShareLink(item: picture, preview: SharePreview(language.text("Monthly report", "Ամսվա հաշվետվություն"), image: picture.preview)) {
            WideButtonLabel(title: language.text("Share", "Կիսվել"), systemImage: "square.and.arrow.up")
        }
        .buttonStyle(.glassProminent).tint(.prominentFill).accessibilityIdentifier("share-report")
        .padding(.horizontal, 16).padding(.vertical, 8)
    }
}

/// What is shared. Always dark and at the same size, whatever the phone is set to.
private struct ReportPoster: View {
    let report: MonthlyReport
    let language: TrainingLanguage
    let measure: (ExerciseDefinition) -> SetMeasure
    private static let most = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 4) {
                Text(language.text("Amoor", "Ամուր")).font(.system(size: 17, weight: .bold, design: .rounded)).foregroundStyle(.mint)
                Text(language.month(report.month)).font(.system(size: 32, weight: .bold, design: .rounded)).foregroundStyle(.white)
            }
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 16) {
                GridRow { total(.workouts); total(.minutes) }
                GridRow { total(.volume); total(.sets) }
            }
            if !report.regions.isEmpty { RegionRadar(report: report, language: language) }
            if !report.records.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Label { Text(language.text("New records: \(report.recordCount)", "Նոր ռեկորդներ՝ \(report.recordCount)")).foregroundStyle(.white) } icon: {
                        Image(systemName: "trophy.fill").foregroundStyle(Color.recordGold)
                    }.font(.system(size: 17, weight: .semibold))
                    ForEach(report.records.prefix(Self.most)) { item in
                        HStack(alignment: .firstTextBaseline) {
                            Text(item.exercise.name(language)).lineLimit(1)
                            Spacer(minLength: 12)
                            if let record = item.records.first { Text(record.text(measure(item.exercise), language)).foregroundStyle(.white.opacity(0.7)).fixedSize() }
                        }.font(.system(size: 14)).foregroundStyle(.white)
                    }
                }
            }
        }
        .padding(28).frame(width: 390, alignment: .leading).background(Color.clipBackground)
        .dynamicTypeSize(.large)
    }

    private func total(_ measure: MonthlyReport.Measure) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(measure.text(report.totals.value(measure), language)).font(.system(size: 24, weight: .bold, design: .rounded)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.6)
            Text(measure.title(language)).font(.system(size: 13)).foregroundStyle(.white.opacity(0.7))
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

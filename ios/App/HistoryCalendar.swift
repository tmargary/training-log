import SwiftUI
import TrainingCore

/// Months to swipe through, with a dot for every workout. Choosing a training day shows its workouts.
struct HistoryCalendar: View {
    let days: [Date: [WorkoutSession]]
    let language: TrainingLanguage
    @Binding var month: Date
    @Binding var selected: Date
    @ScaledMetric(relativeTo: .callout) private var rowHeight = 46.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private static let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)
    private let calendar = Calendar.current

    var body: some View {
        let months = months, current = start(of: month)
        VStack(spacing: 8) {
            header(months, current)
            LazyVGrid(columns: Self.columns, spacing: 2) {
                ForEach(weekdays, id: \.short) { Text($0.short).font(.caption2).foregroundStyle(Color.secondaryText).accessibilityLabel($0.full) }
            }
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 0) {
                    ForEach(months, id: \.self) { grid($0).containerRelativeFrame(.horizontal) }
                }.scrollTargetLayout()
            }
            .scrollIndicators(.hidden).scrollTargetBehavior(.paging)
            .scrollPosition(id: Binding(get: { current }, set: { if let new = $0 { month = new } }))
            .defaultScrollAnchor(.trailing)
            // Months have four to six weeks.
            .frame(height: CGFloat((WorkoutHistory().grid(of: current).count + 6) / 7) * rowHeight)
            Text(summary(current)).font(.footnote).foregroundStyle(Color.secondaryText).contentTransition(.opacity).accessibilityIdentifier("month-summary")
        }
        .padding(.vertical, 8)
        .motion(Motion.enter, value: current)
        .sensoryFeedback(.selection, trigger: selected)
        .sensoryFeedback(.selection, trigger: current)
    }

    private func start(of date: Date) -> Date { calendar.dateInterval(of: .month, for: date)?.start ?? date }

    /// Every month from the first workout to today, so gaps can be seen as well.
    private var months: [Date] {
        let last = max(start(of: Date()), days.keys.max().map(start) ?? .distantPast)
        var result = [days.keys.min().map(start) ?? last]
        while let next = result.last.flatMap({ calendar.date(byAdding: .month, value: 1, to: $0) }), next <= last { result.append(next) }
        return result
    }

    private func summary(_ month: Date) -> String {
        let workouts = days.filter { start(of: $0.key) == month }.flatMap(\.value)
        guard !workouts.isEmpty else { return language.text("No workouts this month", "Այս ամիս մարզումներ չկան") }
        return language.workouts(workouts.count) + " · " + language.sets(workouts.reduce(0) { $0 + $1.loggedSets })
    }

    /// Monday first, as in the grid.
    private var weekdays: [(short: String, full: String)] {
        var localized = calendar
        localized.locale = language.locale
        let names = Array(zip(localized.shortStandaloneWeekdaySymbols, localized.standaloneWeekdaySymbols)).map { (short: $0, full: $1) }
        return Array(names.dropFirst()) + names.prefix(1)
    }

    private func header(_ months: [Date], _ current: Date) -> some View {
        HStack {
            move(-1, "chevron.left", language.text("Previous month", "Նախորդ ամիս"), current).disabled(current <= months[0])
            Spacer()
            Menu {
                let years = Dictionary(grouping: months) { calendar.component(.year, from: $0) }
                ForEach(years.keys.sorted(by: >), id: \.self) { year in
                    Section(String(year)) {
                        ForEach((years[year] ?? []).reversed(), id: \.self) { date in
                            Button { go(to: date) } label: { Text(date, format: .dateTime.month(.wide)) }
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(current, format: .dateTime.month(.wide).year()).font(.headline).contentTransition(.opacity)
                    Image(systemName: "chevron.down").font(.caption.bold()).accessibilityHidden(true)
                }.foregroundStyle(Color.primary).frame(minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(.borderless).accessibilityIdentifier("choose-month")
            Spacer()
            move(1, "chevron.right", language.text("Next month", "Հաջորդ ամիս"), current).disabled(current >= months[months.count - 1])
        }
    }

    private func move(_ step: Int, _ symbol: String, _ title: String, _ current: Date) -> some View {
        Button { if let date = calendar.date(byAdding: .month, value: step, to: current) { go(to: date) } } label: {
            Image(systemName: symbol).font(.headline).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(.borderless).accessibilityLabel(title)
    }

    /// Slides there, as a swipe would.
    private func go(to date: Date) { withAnimation(reduceMotion ? nil : Motion.value) { month = date } }

    private func grid(_ month: Date) -> some View {
        LazyVGrid(columns: Self.columns, spacing: 2) {
            ForEach(Array(WorkoutHistory().grid(of: month).enumerated()), id: \.offset) { _, day in
                if let day { cell(day) } else { Color.clear.frame(height: 1).accessibilityHidden(true) }
            }
        }
    }

    private func cell(_ day: Date) -> some View {
        let count = days[day]?.count ?? 0
        let isSelected = day == selected, isToday = calendar.isDateInToday(day)
        return Button { selected = day } label: {
            VStack(spacing: 3) {
                Text(day, format: .dateTime.day()).font(.callout.weight(count > 0 || isToday ? .bold : .regular)).monospacedDigit()
                    .foregroundStyle(isSelected ? Color.white : isToday ? .brand : count > 0 ? .primary : .secondaryText)
                HStack(spacing: 3) {
                    ForEach(0..<min(3, count), id: \.self) { _ in Circle().fill(isSelected ? Color.white : .mint).frame(width: 5, height: 5) }
                }.frame(height: 5)
            }
            .frame(maxWidth: .infinity, minHeight: rowHeight - 2)
            .background(isSelected ? Color.prominentFill : count > 0 ? .mint.opacity(0.14) : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(count == 0)
        .accessibilityLabel(Text(day, format: .dateTime.day().month(.wide)))
        .accessibilityValue(count > 0 ? language.workouts(count) : "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(count > 0 ? "training-day" : "rest-day")
    }
}

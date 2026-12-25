import SwiftUI
import TrainingCore

/// Chooses how much body weight history the charts show. The choice is remembered and shared by them.
struct ChartPeriodPicker: View {
    static let key = "training.weightPeriod"
    @Binding var period: ChartPeriod
    let language: TrainingLanguage

    var body: some View {
        Picker(language.text("Period", "Ժամանակահատված"), selection: $period) {
            ForEach(ChartPeriod.allCases, id: \.self) { Text(title($0)).tag($0) }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("weight-period")
        .sensoryFeedback(.selection, trigger: period)
    }

    private func title(_ period: ChartPeriod) -> String {
        switch period {
        case .threeMonths: language.text("3 mo", "3 ամիս")
        case .sixMonths: language.text("6 mo", "6 ամիս")
        case .year: language.text("1 yr", "1 տարի")
        case .all: language.text("All", "Բոլորը")
        }
    }
}

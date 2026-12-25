import SwiftUI
import TrainingCore

/// Tells about a record of the running workout. A fresh one climbs from the earlier best.
struct LiveRecordLabel: View {
    let record: LiveRecord
    let language: TrainingLanguage
    @State private var shown: Double

    init(record: LiveRecord, isFresh: Bool, language: TrainingLanguage) {
        self.record = record
        self.language = language
        _shown = State(initialValue: isFresh ? record.previous : record.now)
    }

    var body: some View {
        Label {
            Text(language.text("New record · est. max ", "Նոր ռեկորդ · գնահատված առավելագույնը՝ ") + language.kilograms(shown, digits: 1)).rollingNumber(shown)
        } icon: {
            Image(systemName: "trophy.fill").symbolEffect(.bounce, value: shown)
        }
        .font(.subheadline.weight(.semibold)).foregroundStyle(Color.caution)
        .task(id: record.now) {
            // The trophy in the row of the set lands first.
            if shown != record.now, (try? await Task.sleep(for: .milliseconds(350))) == nil { return }
            shown = record.now
        }
    }
}

/// The row of the set that holds the record: slightly golden, with a light that passes over it once when it is fresh.
struct RecordRowBackground: View {
    let isFresh: () -> Bool
    @State private var passed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Color.cardSurface
            .overlay(Color.recordGold.opacity(0.1))
            .overlay {
                GeometryReader { row in
                    let width = row.size.width * 0.5
                    LinearGradient(colors: [.clear, Color.recordGold.opacity(0.45), .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: width)
                        .offset(x: passed ? row.size.width : -width)
                }
            }
            .clipped()
            .onAppear {
                guard !reduceMotion, isFresh() else { return }
                withAnimation(.easeInOut(duration: 0.9).delay(0.15)) { passed = true }
            }
    }
}

import SwiftUI
import TrainingCore
import UIKit

/// A large number that can be typed or changed with the buttons beside it.
struct StepperField: View {
    let title: String
    let name: String
    @Binding var text: String
    /// Shown in grey while the field is empty. A number also stands for its value.
    let placeholder: String
    let step: Double
    /// Turns the text into the number the buttons change, and back. Time is a number of seconds here, however it is typed.
    var read: (String) -> Double? = { Double(userInput: $0) }
    var write: (Double) -> String = { $0.inputText }
    /// Set where time can be typed in minutes or seconds. The title then switches between them.
    var timeUnit: Binding<TimeUnit>? = nil
    let keyboard: UIKeyboardType
    let identifier: String
    let language: TrainingLanguage
    @FocusState private var isFocused: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 0) {
                button("minus", by: -step, label: language.text("Decrease ", "Նվազեցնել՝ ") + name)
                TextField(placeholder, text: $text)
                    .font(.title.bold()).monospacedDigit().multilineTextAlignment(.center).minimumScaleFactor(0.6)
                    .foregroundStyle(rolls ? Color.clear : .primary)
                    .keyboardType(keyboard).focused($isFocused)
                    .accessibilityIdentifier(identifier).accessibilityLabel(name)
                    .overlay {
                        // A text field cannot roll its digits, so a copy on top does while nobody types.
                        Text(text).font(.title.bold()).lineLimit(1).minimumScaleFactor(0.6).rollingNumber(read(text) ?? 0)
                            .opacity(rolls ? 1 : 0).allowsHitTesting(false).accessibilityHidden(true)
                    }
                button("plus", by: step, label: language.text("Increase ", "Ավելացնել՝ ") + name)
            }
            if let timeUnit { unitButton(timeUnit) } else { caption(title).accessibilityHidden(true) }
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(Color.imageBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .closesKeyboardOnTapOutside($isFocused)
        // Typing replaces the suggested value instead of adding digits to it.
        .task(id: isFocused) {
            guard isFocused else { return }
            // The tap that opens the keyboard also places the cursor, so the text is selected right after it.
            try? await Task.sleep(for: .milliseconds(80))
            if !Task.isCancelled { UIApplication.shared.sendAction(#selector(UIResponder.selectAll(_:)), to: nil, from: nil, for: nil) }
        }
        .sensoryFeedback(.selection, trigger: text) { _, _ in !isFocused }
    }

    /// The grey placeholder of an empty field belongs to the field itself.
    private var rolls: Bool { !isFocused && !text.isEmpty }

    private func caption(_ text: String) -> some View { Text(text).font(.caption).foregroundStyle(Color.secondaryText) }

    /// Switches between the two units. A menu would give the keyboard back to the field when it closes, although it was left.
    private func unitButton(_ selection: Binding<TimeUnit>) -> some View {
        Button { selection.wrappedValue = selection.wrappedValue == .minutes ? .seconds : .minutes } label: {
            HStack(spacing: 4) {
                caption(title)
                Image(systemName: "arrow.left.arrow.right").font(.caption2).foregroundStyle(Color.brand)
            }
            .frame(minWidth: 88, minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        // Larger to touch than it looks, so the field stays as high as the one beside it.
        .padding(.vertical, typeSize.isAccessibilitySize ? 0 : -14)
        .accessibilityLabel(language.text("Minutes or seconds", "Րոպե կամ վայրկյան")).accessibilityValue(title).accessibilityIdentifier("time-unit")
    }

    private func button(_ symbol: String, by change: Double, label: String) -> some View {
        let value = read(text) ?? read(placeholder) ?? 0
        return Button { text = write(max(0, value + change)) } label: {
            Image(systemName: symbol).font(.headline).frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.borderless).buttonRepeatBehavior(.enabled).accessibilityLabel(label)
        // Nothing is below zero.
        .disabled(change < 0 && value <= 0)
    }
}

extension Double {
    /// Plain digits for a text field, readable by `Double(userInput:)` in every language.
    var inputText: String { formatted(.number.grouping(.never).precision(.fractionLength(0...6)).locale(Locale(identifier: "en_US_POSIX"))) }
}

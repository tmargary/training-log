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
    let keyboard: UIKeyboardType
    let identifier: String
    let language: TrainingLanguage
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 0) {
                button("minus", by: -step, label: language.text("Decrease ", "Նվազեցնել՝ ") + name)
                TextField(placeholder, text: $text)
                    .font(.title.bold()).monospacedDigit().multilineTextAlignment(.center).minimumScaleFactor(0.6)
                    .keyboardType(keyboard).focused($isFocused)
                    .accessibilityIdentifier(identifier).accessibilityLabel(name)
                button("plus", by: step, label: language.text("Increase ", "Ավելացնել՝ ") + name)
            }
            Text(title).font(.caption).foregroundStyle(Color.secondaryText).accessibilityHidden(true)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(Color.imageBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .background { TapOutside(isActive: isFocused) { isFocused = false } }
        // Typing replaces the suggested value instead of adding digits to it.
        .task(id: isFocused) {
            guard isFocused else { return }
            // The tap that opens the keyboard also places the cursor, so the text is selected right after it.
            try? await Task.sleep(for: .milliseconds(80))
            if !Task.isCancelled { UIApplication.shared.sendAction(#selector(UIResponder.selectAll(_:)), to: nil, from: nil, for: nil) }
        }
        .sensoryFeedback(.selection, trigger: text) { _, _ in !isFocused }
    }

    private func button(_ symbol: String, by change: Double, label: String) -> some View {
        Button { text = max(0, (Double(userInput: text) ?? Double(userInput: placeholder) ?? 0) + change).inputText } label: {
            Image(systemName: symbol).font(.headline).frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.borderless).buttonRepeatBehavior(.enabled).accessibilityLabel(label)
    }
}

/// Reports a tap anywhere in the window except in a text field. The number pads have no key that closes them.
/// The touch still reaches what lies below it, so one tap can leave the field and press a button.
private struct TapOutside: UIViewRepresentable {
    let isActive: Bool
    let action: () -> Void

    func makeUIView(context: Context) -> Anchor { Anchor() }

    func updateUIView(_ view: Anchor, context: Context) {
        view.action = action
        view.recognizer.isEnabled = isActive
    }

    static func dismantleUIView(_ view: Anchor, coordinator: ()) { view.recognizer.view?.removeGestureRecognizer(view.recognizer) }

    /// Puts the recognizer on the window it is shown in, which also covers the bars around the page.
    final class Anchor: UIView, UIGestureRecognizerDelegate {
        var action: () -> Void = {}
        let recognizer = UITapGestureRecognizer()

        init() {
            super.init(frame: .zero)
            isUserInteractionEnabled = false
            recognizer.isEnabled = false
            recognizer.cancelsTouchesInView = false
            recognizer.delaysTouchesEnded = false
            recognizer.delegate = self
            recognizer.addTarget(self, action: #selector(tapped))
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { nil }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            recognizer.view?.removeGestureRecognizer(recognizer)
            window?.addGestureRecognizer(recognizer)
        }

        @objc private func tapped() { action() }

        /// A tap in this field moves the cursor, and one in another field moves the keyboard there.
        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            var view = touch.view
            while let current = view {
                if current is any UITextInput { return false }
                view = current.superview
            }
            return true
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }
}

extension Double {
    /// Plain digits for a text field, readable by `Double(userInput:)` in every language.
    var inputText: String { formatted(.number.grouping(.never).precision(.fractionLength(0...6)).locale(Locale(identifier: "en_US_POSIX"))) }
}

import SwiftUI
import UIKit

extension UIApplication {
    /// Closes the keyboard, whichever field has it, and before that field is gone.
    func closeKeyboard() {
        sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        for case let scene as UIWindowScene in connectedScenes { for window in scene.windows { window.endEditing(true) } }
        KeyboardRemains.shared.clear()
    }
}

/// Clears a keyboard that belongs to no field. iOS can leave one after a menu that opened while typing, and over the next pages
/// when a field disappears. No field can close it, so an invisible one without a keyboard takes it over for a moment.
@MainActor
final class KeyboardRemains: NSObject {
    static let shared = KeyboardRemains()
    /// Whether there was typing since the last time. Most sets are logged without any.
    private var isPossible = false

    override private init() {
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardOpened), name: UIResponder.keyboardWillShowNotification, object: nil)
    }

    @objc private func keyboardOpened() { isPossible = true }

    func clear() {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        guard isPossible, let window = windows.first(where: \.isKeyWindow) else { return }
        let field = UITextField(frame: .zero)
        field.inputView = UIView()
        field.alpha = 0
        field.isAccessibilityElement = false
        window.addSubview(field)
        field.becomeFirstResponder()
        field.resignFirstResponder()
        field.removeFromSuperview()
        isPossible = false
    }
}

extension View {
    /// Leaves a focused text field with a tap anywhere outside the text fields of the window.
    func closesKeyboardOnTapOutside(_ isFocused: FocusState<Bool>.Binding) -> some View {
        background { TapOutside(isActive: isFocused.wrappedValue) { isFocused.wrappedValue = false } }
    }

    /// The same for a text field whose focus nothing else needs.
    func closesKeyboardOnTapOutside() -> some View { modifier(ClosesKeyboard()) }

    /// Reports whether the keyboard covers part of the screen.
    func onKeyboardChange(_ action: @escaping (Bool) -> Void) -> some View {
        onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in action(true) }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in action(false) }
    }
}

private struct ClosesKeyboard: ViewModifier {
    @FocusState private var isFocused: Bool
    func body(content: Content) -> some View { content.focused($isFocused).closesKeyboardOnTapOutside($isFocused) }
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
                // A menu lends the keyboard and returns it. Leaving the field meanwhile would return it to nobody.
                if let button = current as? UIControl, button.showsMenuAsPrimaryAction { return false }
                view = current.superview
            }
            return true
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }
}

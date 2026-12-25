import SwiftUI

/// One choice of an `OptionsPopover`.
struct PopoverOption: Identifiable {
    let id: String
    let title: String
    var detail: String?
    let symbol: String
    var role: ButtonRole?
    var isEnabled = true
    /// Marks the current one of several choices.
    var isSelected = false
    let action: () -> Void
}

/// A ••• button for the navigation bar with a short list of choices.
///
/// The system's `Menu` prepares itself the first time it opens after each start of the app, which froze the workout screen for up to
/// several seconds. A popover opens at once.
struct OptionsPopover: View {
    let title: String
    let options: [PopoverOption]
    @State private var isOpen = false

    var body: some View {
        Button(title, systemImage: "ellipsis") { isOpen = true }.options(options, isPresented: $isOpen)
    }
}

extension View {
    /// Shows a short list of choices that points at this view.
    func options(_ options: [PopoverOption], isPresented: Binding<Bool>) -> some View { modifier(OptionsPresentation(options: options, isPresented: isPresented)) }
}

private struct OptionsPresentation: ViewModifier {
    let options: [PopoverOption]
    @Binding var isPresented: Bool
    /// Runs when the popover is gone, because a sheet or question cannot open above it.
    @State private var chosen: PopoverOption?

    func body(content: Content) -> some View {
        content.popover(isPresented: $isPresented) {
            OptionList(options: options) { chosen = $0; isPresented = false }
                .presentationCompactAdaptation(.popover)
                .onDisappear {
                    let action = chosen?.action
                    chosen = nil
                    action?()
                }
        }
    }
}

/// Reads the text size itself, because the navigation bar limits it for its own buttons.
private struct OptionList: View {
    let options: [PopoverOption]
    let choose: (PopoverOption) -> Void
    @ScaledMetric(relativeTo: .body) private var symbolWidth = 28.0
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) { ForEach(options, content: row) }.padding(.vertical, 8)
        }
        .scrollBounceBehavior(.basedOnSize)
        // Large text wraps, and the height is measured for this width.
        .frame(minWidth: 250, idealWidth: typeSize.isAccessibilitySize ? 340 : nil)
    }

    private func row(_ option: PopoverOption) -> some View {
        Button(role: option.role) { choose(option) } label: {
            HStack(spacing: 14) {
                if !typeSize.isAccessibilitySize { Image(systemName: option.symbol).frame(width: symbolWidth).accessibilityHidden(true) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(option.title)
                    if let detail = option.detail { Text(detail).font(.subheadline).foregroundStyle(Color.secondaryText) }
                }
                Spacer(minLength: 0)
                if option.isSelected { Image(systemName: "checkmark").foregroundStyle(Color.brand).accessibilityHidden(true) }
            }
            .foregroundStyle(option.role == .destructive ? Color.red : .primary)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 20).padding(.vertical, 8)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowStyle())
        .disabled(!option.isEnabled)
        .accessibilityIdentifier(option.id)
        .accessibilityAddTraits(option.isSelected ? .isSelected : [])
    }

    private struct RowStyle: ButtonStyle {
        @Environment(\.isEnabled) private var isEnabled
        func makeBody(configuration: Configuration) -> some View {
            configuration.label.opacity(isEnabled ? 1 : 0.4).background(Color.primary.opacity(configuration.isPressed ? 0.1 : 0))
        }
    }
}

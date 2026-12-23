import SwiftUI

extension View {
    /// Stops the screen from locking by itself while this view is visible.
    func keepsScreenOn(_ isOn: Bool) -> some View {
        onChange(of: isOn, initial: true) { _, isOn in UIApplication.shared.isIdleTimerDisabled = isOn }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}

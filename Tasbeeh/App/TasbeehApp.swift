import SwiftUI
import UIKit

@main
struct TasbeehApp: App {
    @StateObject var store = TasbeehStore()
    @StateObject var toasts = ToastCenter()
    @StateObject var modals = ModalPresenter()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(toasts)
                .environmentObject(modals)
                // The whole app is Arabic and right-to-left (the original wrapped everything in dir="rtl").
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "ar"))
                .preferredColorScheme(colorScheme(for: store.prefs.theme))
                .tint(Theme.primary)
                // Keep very large accessibility sizes from breaking the fixed-size counter screen.
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
                    store.flush()
                }
        }
    }

    /// `next-themes` defaultTheme="system": follow the system until the user picks light or dark.
    private func colorScheme(for theme: AppTheme) -> ColorScheme? {
        switch theme {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

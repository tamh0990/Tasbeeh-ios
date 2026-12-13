import SwiftUI
import UIKit

/// Colour tokens ported 1:1 from the original `client/src/index.css`
/// (`:root` = light, `.dark` = dark). Values are the sRGB equivalents of the HSL tokens.
enum Theme {
    private static func dynamic(light: (CGFloat, CGFloat, CGFloat), dark: (CGFloat, CGFloat, CGFloat)) -> Color {
        Color(UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        })
    }

    /// --background: 120 10% 98% / 152 30% 6%
    static let background = dynamic(light: (0.978, 0.982, 0.978), dark: (0.042, 0.078, 0.0612))
    /// --foreground: 152 40% 15% / 152 10% 90%
    static let foreground = dynamic(light: (0.090, 0.210, 0.154), dark: (0.890, 0.910, 0.9007))
    /// --card: 0 0% 100% / 152 25% 10%
    static let card = dynamic(light: (1, 1, 1), dark: (0.075, 0.125, 0.1017))
    /// --primary: 152 40% 25% / 152 40% 40%
    static let primary = dynamic(light: (0.150, 0.350, 0.2567), dark: (0.240, 0.560, 0.4107))
    /// --primary-foreground: 0 0% 100% / 152 40% 5%
    static let primaryForeground = dynamic(light: (1, 1, 1), dark: (0.030, 0.070, 0.0513))
    /// --secondary: 152 20% 90% / 152 30% 15%
    static let secondary = dynamic(light: (0.880, 0.920, 0.9013), dark: (0.105, 0.195, 0.153))
    /// --secondary-foreground: 152 40% 25% / 152 10% 90%
    static let secondaryForeground = dynamic(light: (0.150, 0.350, 0.2567), dark: (0.890, 0.910, 0.9007))
    /// --muted-foreground: 152 10% 45% / 152 10% 60%
    static let mutedForeground = dynamic(light: (0.405, 0.495, 0.453), dark: (0.560, 0.640, 0.6027))
    /// --accent (gold): 43 74% 49% / 43 70% 55%
    static let accent = dynamic(light: (0.8526, 0.6471, 0.1274), dark: (0.865, 0.6865, 0.235))
    /// --destructive: 0 84% 60% / 0 62% 30%
    static let destructive = dynamic(light: (0.936, 0.264, 0.264), dark: (0.486, 0.114, 0.114))
    /// --destructive-foreground: 210 40% 98% / 152 10% 90%
    static let destructiveForeground = dynamic(light: (0.972, 0.980, 0.988), dark: (0.890, 0.910, 0.9007))
    /// --border: 152 10% 90% / 152 25% 15%
    static let border = dynamic(light: (0.890, 0.910, 0.9007), dark: (0.1125, 0.1875, 0.1525))

    /// Text on the tap button. The original used --primary-foreground in both themes,
    /// which made the count almost invisible in dark mode (near-black on dark green).
    /// Light mode is unchanged (white); dark mode uses --foreground so the count is readable.
    static let tapButtonText = dynamic(light: (1, 1, 1), dark: (0.890, 0.910, 0.9007))
}

/// Fonts used by the original: Tajawal (`--font-sans`) for UI text, Amiri (`--font-serif`) for headings & adhkar.
/// Both are bundled (Resources/Fonts) so the app works offline – the original loaded them from Google Fonts.
enum AppFont {
    enum Sans: String {
        case light = "Tajawal-Light"
        case regular = "Tajawal-Regular"
        case medium = "Tajawal-Medium"
        case bold = "Tajawal-Bold"
        case extraBold = "Tajawal-ExtraBold"
        /// CSS weight 600 resolves to Tajawal's 700 face (no 600 face exists).
        static let semibold = Sans.bold
    }

    /// Tajawal. Scales with Dynamic Type relative to `style`.
    static func sans(_ size: CGFloat, _ weight: Sans = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(weight.rawValue, size: size, relativeTo: style)
    }

    /// Tajawal at a fixed size (counter digits, tab bar labels) so the layout never breaks.
    static func sansFixed(_ size: CGFloat, _ weight: Sans = .regular) -> Font {
        .custom(weight.rawValue, fixedSize: size)
    }

    /// Amiri. `bold` = 700 (also used for CSS 600, which resolves to the bold face).
    static func serif(_ size: CGFloat, bold: Bool = true, relativeTo style: Font.TextStyle = .title3) -> Font {
        .custom(bold ? "Amiri-Bold" : "Amiri-Regular", size: size, relativeTo: style)
    }
}

/// Lucide icons (the exact icon set/version used by the original, lucide-react 0.453.0),
/// bundled as vector template images in Assets.xcassets/Lucide.
enum LucideName: String {
    case house, bookOpen = "book-open", chart = "chart-no-axes-column", settings
    case refresh = "refresh-cw", chevronDown = "chevron-down", plus, trash = "trash-2", check
    case award, target, activity, moon, sun, vibrate, bell, info, x
}

struct LucideIcon: View {
    let name: LucideName
    var size: CGFloat = 24

    var body: some View {
        Image("lucide-\(name.rawValue)")
            .renderingMode(.template)
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

extension View {
    /// The original's `shadow-sm` / `shadow-md` / `shadow-lg` Tailwind shadows.
    func tailwindShadow(_ level: ShadowLevel, color: Color = .black) -> some View {
        switch level {
        case .sm: return self.shadow(color: color.opacity(0.06), radius: 1.5, x: 0, y: 1)
        case .md: return self.shadow(color: color.opacity(0.10), radius: 4, x: 0, y: 3)
        case .lg: return self.shadow(color: color.opacity(0.10), radius: 10, x: 0, y: 8)
        }
    }
}

enum ShadowLevel { case sm, md, lg }

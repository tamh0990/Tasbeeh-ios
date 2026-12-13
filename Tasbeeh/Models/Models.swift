import Foundation

/// Same shape as the original `adhkar` table (shared/schema.ts).
struct Dhikr: Codable, Identifiable, Equatable {
    let id: Int
    var text: String
    var isCustom: Bool
    var historicalCount: Int
}

/// Same shape as the original `sessions` table (shared/schema.ts).
struct TasbeehSession: Codable, Identifiable, Equatable {
    let id: Int
    let dhikrId: Int
    let count: Int
    let timestamp: Date
}

enum AppTheme: String, Codable {
    case system, light, dark
}

/// Same fields as the original `tasbeeh_prefs` localStorage object (hooks/use-preferences.ts),
/// plus the theme that `next-themes` used to keep in localStorage.
struct Preferences: Codable, Equatable {
    var vibrationEnabled: Bool = true
    var milestoneAlertsEnabled: Bool = true
    var activeDhikrId: Int? = nil
    var currentCount: Int = 0
    var theme: AppTheme = .system

    init() {}

    // Tolerant decoding: any missing key falls back to its default (same as `{...defaults, ...stored}`).
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = Preferences()
        let vibration: Bool? = try? c.decodeIfPresent(Bool.self, forKey: .vibrationEnabled)
        let milestones: Bool? = try? c.decodeIfPresent(Bool.self, forKey: .milestoneAlertsEnabled)
        let active: Int? = try? c.decodeIfPresent(Int.self, forKey: .activeDhikrId)
        let count: Int? = try? c.decodeIfPresent(Int.self, forKey: .currentCount)
        let storedTheme: AppTheme? = try? c.decodeIfPresent(AppTheme.self, forKey: .theme)
        vibrationEnabled = vibration ?? d.vibrationEnabled
        milestoneAlertsEnabled = milestones ?? d.milestoneAlertsEnabled
        activeDhikrId = active
        currentCount = max(0, count ?? d.currentCount)
        theme = storedTheme ?? d.theme
    }
}

/// Repetition + virtue shown on the adhkar cards (copied verbatim from pages/dhikr-list.tsx).
struct VirtueInfo {
    let repetition: String
    let virtue: String
}

enum AppContent {
    /// Default adhkar seeded on first launch, in the original order (server/routes.ts → seedDatabase).
    static let defaultAdhkar = [
        "سبحان الله",
        "الحمد لله",
        "الله أكبر",
        "لا إله إلا الله",
        "سبحان الله وبحمده",
        "سبحان الله العظيم",
    ]

    static let virtues: [String: VirtueInfo] = [
        "سبحان الله": VirtueInfo(
            repetition: "١٠٠ مرة قبل طلوع الشمس وقبل غروبها",
            virtue: "كان أفضل من مئة بدنة"),
        "الحمد لله": VirtueInfo(
            repetition: "١٠٠ مرة قبل طلوع الشمس وقبل غروبها",
            virtue: "كان أفضل من مئة فرس يُحمل عليها في سبيل الله"),
        "الله أكبر": VirtueInfo(
            repetition: "١٠٠ مرة قبل طلوع الشمس وقبل غروبها",
            virtue: "كان أفضل من عتق مئة رقبة"),
        "لا إله إلا الله": VirtueInfo(
            repetition: "١٠٠ مرة قبل طلوع الشمس وقبل غروبها",
            virtue: "لم يأت أحد يوم القيامة بعمل أفضل منه إلا من قال مثل قوله أو زاد عليه"),
        "لا إله إلا الله وحده لا شريك له له الملك وله الحمد وهو على كل شيء قدير": VirtueInfo(
            repetition: "١٠٠ مرة قبل طلوع الشمس وقبل غروبها",
            virtue: "لم يأت أحد يوم القيامة بعمل أفضل منه إلا من قال مثل قوله أو زاد عليه"),
        "سبحان الله وبحمده": VirtueInfo(
            repetition: "١٠٠ مرة في اليوم",
            virtue: "حُطَّت خطاياه وإن كانت مثل زبد البحر"),
        "سبحان الله العظيم": VirtueInfo(
            repetition: "يُكثر منها",
            virtue: "كلمة حبيبة إلى الرحمن خفيفة على اللسان ثقيلة في الميزان"),
    ]

    /// Counts that trigger the milestone alert (pages/home.tsx).
    static let milestones: Set<Int> = [33, 66, 99, 100]

    /// Day names indexed like JavaScript `Date.getDay()` (0 = Sunday).
    static let dayNames = ["الأحد", "الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت"]
}

/// Port of `toArabicNumerals` (hooks/use-preferences.ts): replaces ASCII digits with Arabic-Indic digits.
func toArabicNumerals(_ value: Int) -> String {
    toArabicNumerals(String(value))
}

func toArabicNumerals(_ value: String) -> String {
    let digits: [Character] = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]
    return String(value.map { ch -> Character in
        if let d = ch.wholeNumberValue, ch.isASCII { return digits[d] }
        return ch
    })
}

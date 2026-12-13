import SwiftUI

/// Port of `pages/settings.tsx` – "الإعدادات".
struct SettingsView: View {
    @EnvironmentObject var store: TasbeehStore
    @Environment(\.colorScheme) var colorScheme

    private var appVersion: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "1.0.0"
    }

    var body: some View {
        let isDark = colorScheme == .dark

        ScrollView {
            VStack(spacing: 20) {
                SettingsSection(title: "تفضيلات التطبيق") {
                    SettingRow(
                        icon: .vibrate,
                        title: "الاهتزاز عند التسبيح",
                        description: "تفعيل التنبيه اللمسي مع كل ضغطة",
                        isOn: Binding(get: { store.prefs.vibrationEnabled },
                                      set: { store.setVibration($0) })
                    )

                    Theme.border.opacity(0.4)
                        .frame(height: 1)
                        .padding(.horizontal, 20)

                    SettingRow(
                        icon: .bell,
                        title: "تنبيهات المحطات",
                        description: "تنبيه عند الوصول إلى ٣٣، ٦٦، ٩٩، ١٠٠",
                        isOn: Binding(get: { store.prefs.milestoneAlertsEnabled },
                                      set: { store.setMilestoneAlerts($0) })
                    )
                }

                SettingsSection(title: "المظهر") {
                    SettingRow(
                        icon: isDark ? .moon : .sun,
                        title: "الوضع الليلي",
                        description: "تغيير ألوان التطبيق لراحة العين",
                        isOn: Binding(get: { isDark },
                                      set: { store.setTheme($0 ? .dark : .light) })
                    )
                }

                SettingsSection(title: "معلومات التطبيق") {
                    HStack(spacing: 16) {
                        AppBadge()
                        VStack(alignment: .leading, spacing: 2) {
                            Text("مسبحة – عداد الأذكار")
                                .font(AppFont.sans(18, .bold, relativeTo: .headline))
                                .foregroundColor(Theme.foreground)
                            Text("الإصدار \(toArabicNumerals(appVersion))")
                                .font(AppFont.sans(14, .regular, relativeTo: .subheadline))
                                .foregroundColor(Theme.mutedForeground)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(20)
                    .accessibilityElement(children: .combine)

                    HStack(alignment: .top, spacing: 10) {
                        LucideIcon(name: .info, size: 16)
                            .padding(.top, 2)
                        Text("تطبيق مصمم خصيصاً للمساعدة في ذكر الله بشكل ميسر وجميل.")
                            .font(AppFont.sans(14, .regular, relativeTo: .subheadline))
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .foregroundColor(Theme.mutedForeground)
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .padding(.bottom, 20)
                }
            }
            .padding(20)
            .padding(.bottom, 20)
        }
        .scrollIndicators(.hidden)
    }
}

/// The square "م" logo tile from the About section.
struct AppBadge: View {
    var body: some View {
        Text("م")
            .font(AppFont.serif(24, relativeTo: .title2))
            .foregroundColor(Theme.primaryForeground)
            .frame(width: 56, height: 56)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(LinearGradient(colors: [Theme.primary, Theme.accent],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .tailwindShadow(.md)
            .accessibilityHidden(true)
    }
}

/// `section.bg-card.rounded-3xl` with its tinted header strip.
private struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(AppFont.sans(16, .bold, relativeTo: .body))
                .foregroundColor(Theme.foreground)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .background(Theme.secondary.opacity(0.2))
                .overlay(alignment: .bottom) {
                    Theme.border.opacity(0.5).frame(height: 1)
                }
                .accessibilityAddTraits(.isHeader)

            content()
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Theme.border.opacity(0.5), lineWidth: 1))
        .tailwindShadow(.sm)
    }
}

/// One settings row: icon (right), title + description, switch (left). Identical height for every row.
private struct SettingRow: View {
    let icon: LucideName
    let title: String
    let description: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 16) {
            LucideIcon(name: icon, size: 22)
                .foregroundColor(Theme.primary)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Theme.secondary))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AppFont.sans(15, .semibold, relativeTo: .subheadline))
                    .foregroundColor(Theme.foreground)
                Text(description)
                    .font(AppFont.sans(12, .regular, relativeTo: .caption))
                    .foregroundColor(Theme.mutedForeground)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .tint(Theme.primary)
                .accessibilityHint(description)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .frame(minHeight: 72)
    }
}

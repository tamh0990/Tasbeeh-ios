import SwiftUI

/// The four tabs of the original bottom navigation, in the same order (first = right-most in RTL).
enum AppTab: CaseIterable, Hashable {
    case counter, dhikr, stats, settings

    var label: String {
        switch self {
        case .counter: return "العداد"
        case .dhikr: return "الأذكار"
        case .stats: return "الإحصائيات"
        case .settings: return "الإعدادات"
        }
    }

    var icon: LucideName {
        switch self {
        case .counter: return .house
        case .dhikr: return .bookOpen
        case .stats: return .chart
        case .settings: return .settings
        }
    }

    /// Header title (`MobileLayout title=`). The counter screen has no header.
    var title: String? {
        switch self {
        case .counter: return nil
        case .dhikr: return "الأذكار وفضائلها"
        case .stats: return "الإحصائيات"
        case .settings: return "الإعدادات"
        }
    }
}

/// Port of `components/layout.tsx` (MobileLayout): optional glass header, animated content, glass bottom nav.
struct RootView: View {
    @EnvironmentObject var toasts: ToastCenter
    @State var tab: AppTab = .counter
    @Namespace var navNamespace

    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 0) {
                if let title = tab.title {
                    HeaderBar(title: title)
                        .transition(.opacity)
                }

                ZStack {
                    screen(for: tab)
                        .id(tab)
                        .transition(
                            .asymmetric(
                                insertion: .opacity.combined(with: .offset(y: 10)),
                                removal: .opacity.combined(with: .offset(y: -10))
                            )
                        )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()

                BottomNav(selection: $tab, namespace: navNamespace)
            }
            .frame(maxWidth: 448) // max-w-md
            .frame(maxWidth: .infinity)
            .background(Theme.background.ignoresSafeArea())
            .ignoresSafeArea(.keyboard)

            if let toast = toasts.current {
                ToastView(toast: toast) { toasts.dismiss(id: toast.id) }
                    .padding(16)
                    .frame(maxWidth: 448)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(1)
            }

            ModalHost()
                .zIndex(2)
        }
        .onAppear { Haptics.prepare() }
    }

    @ViewBuilder
    private func screen(for tab: AppTab) -> some View {
        switch tab {
        case .counter: HomeView()
        case .dhikr: DhikrListView()
        case .stats: StatsView()
        case .settings: SettingsView()
        }
    }
}

/// `header.ios-glass`: translucent background, blur, hairline bottom border, centred Amiri title.
struct HeaderBar: View {
    let title: String

    var body: some View {
        Text(title)
            .font(AppFont.serif(20, relativeTo: .title3))
            .tracking(0.5)
            .foregroundColor(Theme.foreground)
            .lineLimit(1)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .background(GlassBackground(edge: .top))
            .accessibilityAddTraits(.isHeader)
    }
}

/// `.ios-glass` = `bg-background/80 backdrop-blur-xl border-border/50`.
struct GlassBackground: View {
    let edge: Edge

    var body: some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial)
            Theme.background.opacity(0.8)
        }
        .overlay(alignment: edge == .top ? .bottom : .top) {
            Theme.border.opacity(0.5).frame(height: 1)
        }
        .ignoresSafeArea(edges: edge == .top ? .top : .bottom)
    }
}

struct BottomNav: View {
    @Binding var selection: AppTab
    let namespace: Namespace.ID

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                NavItem(tab: tab, isActive: tab == selection, namespace: namespace) {
                    guard tab != selection else { return }
                    withAnimation(.easeOut(duration: 0.2)) { selection = tab }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 12)
        .background(GlassBackground(edge: .bottom))
    }
}

private struct NavItem: View {
    let tab: AppTab
    let isActive: Bool
    let namespace: Namespace.ID
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                LucideIcon(name: tab.icon, size: 24)
                    .scaleEffect(isActive ? 1.1 : 1)
                Text(tab.label)
                    .font(AppFont.sansFixed(10, .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundColor(isActive ? Theme.primary : Theme.mutedForeground)
            .padding(4)
            .frame(width: 64)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) {
                if isActive {
                    Circle()
                        .fill(Theme.primary)
                        .frame(width: 4, height: 4)
                        .matchedGeometryEffect(id: "nav-indicator", in: namespace)
                        .offset(y: 8)
                }
            }
            .animation(.easeInOut(duration: 0.3), value: isActive)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.label)
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
    }
}

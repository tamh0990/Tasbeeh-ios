import SwiftUI
import UIKit

// MARK: - Haptics

/// Native replacement for `navigator.vibrate`, which does nothing on iPhone
/// (so vibration never actually worked in the original build).
enum Haptics {
    private static let tapGenerator = UIImpactFeedbackGenerator(style: .light)
    private static let notifyGenerator = UINotificationFeedbackGenerator()

    /// `navigator.vibrate(50)` on every tap.
    static func tap() {
        tapGenerator.impactOccurred()
        tapGenerator.prepare()
    }

    /// `navigator.vibrate([100, 50, 100])` on a milestone.
    static func milestone() {
        notifyGenerator.notificationOccurred(.success)
        notifyGenerator.prepare()
    }

    static func prepare() {
        tapGenerator.prepare()
        notifyGenerator.prepare()
    }
}

// MARK: - Toasts

/// Port of the shadcn/ui toaster used by the original (one toast at a time, top of the screen on phones).
@MainActor
final class ToastCenter: ObservableObject {
    enum Style { case standard, primary, destructive }

    struct Toast: Identifiable, Equatable {
        let id = UUID()
        let title: String
        let description: String?
        let style: Style
    }

    @Published private(set) var current: Toast?
    private var dismissTask: Task<Void, Never>?

    /// Default duration matches the original's (radix default 5s) unless the call site set one.
    func show(_ title: String, description: String? = nil, style: Style = .standard, duration: Double = 5) {
        let toast = Toast(title: title, description: description, style: style)
        withAnimation(.easeOut(duration: 0.25)) { current = toast }
        dismissTask?.cancel()
        dismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.dismiss(id: toast.id)
        }
    }

    func dismiss(id: UUID? = nil) {
        guard id == nil || current?.id == id else { return }
        withAnimation(.easeIn(duration: 0.2)) { current = nil }
    }
}

struct ToastView: View {
    let toast: ToastCenter.Toast
    let onDismiss: () -> Void
    @State var dragX: CGFloat = 0

    private var background: Color {
        switch toast.style {
        case .standard: return Theme.background
        case .primary: return Theme.primary
        case .destructive: return Theme.destructive
        }
    }

    private var foreground: Color {
        switch toast.style {
        case .standard: return Theme.foreground
        case .primary: return Theme.primaryForeground
        case .destructive: return Theme.destructiveForeground
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(toast.title)
                .font(AppFont.sans(14, .semibold, relativeTo: .subheadline))
            if let description = toast.description {
                Text(description)
                    .font(AppFont.sans(14, .regular, relativeTo: .subheadline))
                    .opacity(0.9)
            }
        }
        .foregroundColor(foreground)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 24)
        .padding(.horizontal, 24)
        .background(background)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(toast.style == .standard ? Theme.border : Color.clear, lineWidth: 1)
        )
        .tailwindShadow(.lg)
        .offset(x: dragX)
        .gesture(
            DragGesture()
                .onChanged { dragX = $0.translation.width }
                .onEnded { value in
                    if abs(value.translation.width) > 80 { onDismiss() } else {
                        withAnimation(.spring()) { dragX = 0 }
                    }
                }
        )
        .onTapGesture(perform: onDismiss)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isStaticText)
    }
}

// MARK: - Modal dialogs

/// Presents the original's centred dialogs (Radix Dialog) above the whole screen, including the tab bar.
@MainActor
final class ModalPresenter: ObservableObject {
    struct Modal: Identifiable {
        let id = UUID()
        let content: AnyView
    }

    @Published private(set) var modal: Modal?

    func present<Content: View>(@ViewBuilder _ content: () -> Content) {
        withAnimation(.easeOut(duration: 0.2)) {
            modal = Modal(content: AnyView(content()))
        }
    }

    func dismiss() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        withAnimation(.easeIn(duration: 0.15)) {
            modal = nil
        }
    }
}

/// The shell of a dialog: rounded card, close (X) button in the top-right corner, dimmed backdrop.
/// `widthFraction` mirrors the original `w-[90%]` / `w-[92%]` classes; max width = `max-w-lg` (512pt).
struct DialogCard<Content: View>: View {
    @EnvironmentObject var modals: ModalPresenter
    var widthFraction: CGFloat = 0.9
    var padding: CGFloat = 24
    @ViewBuilder var content: () -> Content

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                content()
            }
            .padding(padding)
            .frame(width: min(proxy.size.width * widthFraction, 512))
            .background(Theme.background)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Theme.border, lineWidth: 1)
            )
            // Close button: top-right corner (`absolute right-4 top-4`). In RTL, leading = right.
            .overlay(alignment: .topLeading) {
                Button {
                    modals.dismiss()
                } label: {
                    LucideIcon(name: .x, size: 16)
                        .foregroundColor(Theme.foreground)
                        .opacity(0.7)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
                .padding(.leading, 2)
                .accessibilityLabel("إغلاق")
            }
            .tailwindShadow(.lg)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// Root overlay that hosts the active dialog.
struct ModalHost: View {
    @EnvironmentObject var modals: ModalPresenter

    var body: some View {
        ZStack {
            if let modal = modals.modal {
                Color.black.opacity(0.8)
                    .ignoresSafeArea()
                    .onTapGesture { modals.dismiss() }
                    .transition(.opacity)
                    .accessibilityHidden(true)

                modal.content
                    .id(modal.id)
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
    }
}

// MARK: - Buttons

/// `motion.button whileTap={{ scale }}` – the press-to-shrink animation used across the original.
struct PressScaleStyle: ButtonStyle {
    var scale: CGFloat = 0.95

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// Shadcn `Button` look used in dialogs (rounded-xl). Filled or outlined.
struct DialogButton: View {
    enum Kind { case primary, destructive, outline }

    let title: String
    let kind: Kind
    var height: CGFloat = 36
    var font: Font = AppFont.sans(14, .medium, relativeTo: .subheadline)
    var disabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(font)
                .frame(maxWidth: .infinity, minHeight: height)
                .padding(.horizontal, 16)
                .foregroundColor(foreground)
                .background(background)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(kind == .outline ? Theme.foreground : Color.clear, lineWidth: 1)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle(scale: 0.98))
        .disabled(disabled)
        .opacity(disabled ? 0.5 : 1)
    }

    private var background: Color {
        switch kind {
        case .primary: return Theme.primary
        case .destructive: return Theme.destructive
        case .outline: return Color.clear
        }
    }

    private var foreground: Color {
        switch kind {
        case .primary: return Theme.primaryForeground
        case .destructive: return Theme.destructiveForeground
        case .outline: return Theme.foreground
        }
    }
}

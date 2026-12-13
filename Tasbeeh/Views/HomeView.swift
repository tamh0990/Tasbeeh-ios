import SwiftUI

/// Port of `pages/home.tsx` – the counter screen.
struct HomeView: View {
    @EnvironmentObject var store: TasbeehStore
    @EnvironmentObject var toasts: ToastCenter
    @EnvironmentObject var modals: ModalPresenter
    @State var showMilestone = false
    @State var milestoneTask: Task<Void, Never>?
    @State var appeared = false

    var body: some View {
        let state = store.state
        let active = state.activeDhikr

        VStack(spacing: 0) {
            // Top: "تغيير الذكر" + current dhikr
            VStack(spacing: 12) {
                Button {
                    presentPicker()
                } label: {
                    HStack(spacing: 8) {
                        Text("تغيير الذكر")
                            .font(AppFont.sans(14, .medium, relativeTo: .subheadline))
                        LucideIcon(name: .chevronDown, size: 16)
                            .opacity(0.6)
                    }
                    .foregroundColor(Theme.secondaryForeground)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Theme.secondary.opacity(0.6)))
                    .overlay(Capsule().stroke(Theme.border.opacity(0.5), lineWidth: 1))
                }
                .buttonStyle(PressScaleStyle(scale: 0.97))
                .offset(y: appeared ? 0 : -20)
                .opacity(appeared ? 1 : 0)

                Text(active?.text ?? "سبحان الله")
                    .font(AppFont.serif(24, relativeTo: .title2))
                    .lineSpacing(6)
                    .multilineTextAlignment(.center)
                    .foregroundColor(Theme.foreground)
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, minHeight: 64)
                    .accessibilityAddTraits(.isHeader)
            }
            .padding(.top, 8)

            Spacer(minLength: 24)

            TapButton(count: state.prefs.currentCount, action: handleTap)

            Spacer(minLength: 24)

            // Bottom: total (right) + reset (left)
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("المجموع الكلي")
                        .font(AppFont.sans(12, .medium, relativeTo: .caption))
                        .foregroundColor(Theme.mutedForeground)
                    Text(toArabicNumerals(active.map { state.total(for: $0) } ?? state.prefs.currentCount))
                        .font(AppFont.sansFixed(24, .bold))
                        .monospacedDigit()
                        .foregroundColor(Theme.foreground)
                }
                .accessibilityElement(children: .combine)

                Spacer()

                Button {
                    presentResetDialog()
                } label: {
                    HStack(spacing: 8) {
                        LucideIcon(name: .refresh, size: 20)
                        Text("تصفير")
                            .font(AppFont.sans(16, .bold, relativeTo: .body))
                    }
                    .foregroundColor(Theme.foreground)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.card))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Theme.border.opacity(0.5), lineWidth: 1)
                    )
                    .tailwindShadow(.md)
                }
                .buttonStyle(PressScaleStyle(scale: 0.95))
            }
            .padding(.bottom, 16)
        }
        .padding(.vertical, 32)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            // Milestone flash: gold wash at 15% for 1.5s
            Theme.accent
                .opacity(showMilestone ? 0.15 : 0)
                .animation(.easeInOut(duration: 0.3), value: showMilestone)
                .allowsHitTesting(false)
        )
        .onAppear {
            withAnimation(.easeOut(duration: 0.35)) { appeared = true }
        }
    }

    // MARK: Actions

    private func handleTap() {
        let vibration = store.prefs.vibrationEnabled
        let result = store.tap()
        if vibration { Haptics.tap() }

        guard result.isMilestone else { return }
        if vibration { Haptics.milestone() }
        showMilestone = true
        toasts.show("ما شاء الله!",
                     description: "أكملت \(toArabicNumerals(result.count)) تسبيحة",
                     style: .primary,
                     duration: 2)
        milestoneTask?.cancel()
        milestoneTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard !Task.isCancelled else { return }
            showMilestone = false
        }
    }

    private func presentResetDialog() {
        let count = store.prefs.currentCount
        modals.present {
            ResetDialog(count: count) {
                store.reset()
                modals.dismiss()
                toasts.show("تم تصفير العداد والمجموع", description: "تم إعادة الضبط بنجاح", duration: 2)
            }
        }
    }

    private func presentPicker() {
        modals.present {
            DhikrPickerDialog { id in
                store.selectDhikr(id: id)
                modals.dismiss()
                toasts.show("تم تغيير الذكر", duration: 1.5)
            }
        }
    }
}

/// The large round tap button (w-64 h-64) with its two inner rings.
struct TapButton: View {
    let count: Int
    let action: () -> Void
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        Button(action: action) {
            ZStack {
                background
                Circle()
                    .stroke(Theme.primaryForeground.opacity(0.2), lineWidth: 1)
                    .padding(8)
                Circle()
                    .stroke(Theme.primaryForeground.opacity(0.1), lineWidth: 1)
                    .padding(24)

                VStack(spacing: 4) {
                    Text(toArabicNumerals(count))
                        .font(AppFont.sansFixed(96, .bold))
                        .tracking(-2.4)
                        .lineLimit(1)
                        .minimumScaleFactor(0.35)
                        .shadow(color: .black.opacity(0.12), radius: 3, x: 0, y: 4)
                    Text("اضغط للتسبيح")
                        .font(AppFont.sansFixed(16, .medium))
                        .opacity(0.7)
                }
                .foregroundColor(Theme.tapButtonText)
                .padding(.horizontal, 28)
            }
            .frame(width: 256, height: 256)
            .clipShape(Circle())
            .overlay(innerGlow)
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.3 : 0.05), radius: 15, x: 0, y: 10)
            .contentShape(Circle())
        }
        .buttonStyle(PressScaleStyle(scale: 0.93))
        .accessibilityLabel("اضغط للتسبيح")
        .accessibilityValue(toArabicNumerals(count))
    }

    /// `.tap-button-gradient` (light) / `.dark .tap-button-gradient` (dark, with 1px border).
    @ViewBuilder
    private var background: some View {
        if colorScheme == .dark {
            Circle()
                .fill(RadialGradient(colors: [Theme.primary.opacity(0.3), Theme.primary.opacity(0.1)],
                                     center: .center, startRadius: 0, endRadius: 181))
                .overlay(Circle().stroke(Theme.primary.opacity(0.5), lineWidth: 1))
        } else {
            Circle()
                .fill(RadialGradient(colors: [Theme.primary, Theme.primary.opacity(0.8)],
                                     center: .center, startRadius: 0, endRadius: 181))
        }
    }

    /// `inset 0 4px 20px rgba(255,255,255,0.15)`
    private var innerGlow: some View {
        Circle()
            .stroke(Color.white.opacity(0.15), lineWidth: 10)
            .blur(radius: 8)
            .offset(y: 4)
            .clipShape(Circle())
            .allowsHitTesting(false)
    }
}

/// "هل تريد تصفير العداد والمجموع الكلي؟"
struct ResetDialog: View {
    @EnvironmentObject var modals: ModalPresenter
    let count: Int
    let onConfirm: () -> Void

    var body: some View {
        DialogCard(widthFraction: 0.9, padding: 24) {
            VStack(spacing: 0) {
                LucideIcon(name: .refresh, size: 24)
                    .foregroundColor(Theme.destructive)
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(Theme.destructive.opacity(0.1)))
                    .padding(.bottom, 12)

                Text("هل تريد تصفير العداد والمجموع الكلي؟")
                    .font(AppFont.serif(20, relativeTo: .title3))
                    .foregroundColor(Theme.foreground)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Text("سيتم تصفير العداد الحالي (\(toArabicNumerals(count)) تسبيحة) والمجموع الكلي معاً.")
                    .font(AppFont.sans(14, .regular, relativeTo: .subheadline))
                    .foregroundColor(Theme.mutedForeground)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 8)
            }
            .frame(maxWidth: .infinity)

            // Original layout: "نعم" on the right, "إلغاء" on the left (first item = right in RTL).
            HStack(spacing: 12) {
                DialogButton(title: "نعم", kind: .destructive, height: 48,
                             font: AppFont.sans(16, .bold, relativeTo: .body), action: onConfirm)
                DialogButton(title: "إلغاء", kind: .outline, height: 48,
                             font: AppFont.sans(16, .bold, relativeTo: .body)) {
                    modals.dismiss()
                }
            }
            .padding(.top, 36)
        }
    }
}

/// "اختر الذكر" – choose the active dhikr.
struct DhikrPickerDialog: View {
    @EnvironmentObject var store: TasbeehStore
    let onSelect: (Int) -> Void

    var body: some View {
        DialogCard(widthFraction: 0.92, padding: 20) {
            Text("اختر الذكر")
                .font(AppFont.serif(20, relativeTo: .title3))
                .foregroundColor(Theme.foreground)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 4)

            Group {
                // Original showed every item; scrolling only kicks in for long custom lists
                // so the dialog never runs off the screen.
                if store.adhkar.count > 7 {
                    ScrollView { list }
                        .frame(height: 460)
                } else {
                    list
                }
            }
            .padding(.top, 24)
        }
    }

    private var list: some View {
        VStack(spacing: 8) {
            ForEach(store.adhkar) { dhikr in
                let isActive = store.prefs.activeDhikrId == dhikr.id
                Button {
                    onSelect(dhikr.id)
                } label: {
                    Text(dhikr.text)
                        .font(AppFont.serif(16, relativeTo: .body))
                        .lineSpacing(4)
                        .multilineTextAlignment(.leading)
                        .foregroundColor(isActive ? Theme.primary : Theme.foreground)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(isActive ? Theme.primary.opacity(0.1) : Theme.secondary.opacity(0.3))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(isActive ? Theme.primary : Theme.border.opacity(0.3), lineWidth: 1)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressScaleStyle(scale: 0.98))
                .accessibilityAddTraits(isActive ? .isSelected : [])
            }
        }
        .padding(.vertical, 1)
    }
}

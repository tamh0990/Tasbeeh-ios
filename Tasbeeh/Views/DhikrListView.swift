import SwiftUI

/// Port of `pages/dhikr-list.tsx` – "الأذكار وفضائلها".
struct DhikrListView: View {
    @EnvironmentObject var store: TasbeehStore
    @EnvironmentObject var toasts: ToastCenter
    @EnvironmentObject var modals: ModalPresenter

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // "إضافة ذكر مخصص"
                Button {
                    modals.present {
                        AddDhikrDialog { text in
                            if store.addCustomDhikr(text: text) != nil {
                                modals.dismiss()
                                toasts.show("تمت الإضافة بنجاح")
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 8) {
                        LucideIcon(name: .plus, size: 20)
                        Text("إضافة ذكر مخصص")
                            .font(AppFont.sans(16, .bold, relativeTo: .body))
                    }
                    .foregroundColor(Theme.primaryForeground)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.primary))
                    .tailwindShadow(.md)
                }
                .buttonStyle(PressScaleStyle(scale: 0.98))

                ForEach(Array(store.adhkar.enumerated()), id: \.element.id) { index, dhikr in
                    DhikrCard(
                        dhikr: dhikr,
                        total: store.state.total(for: dhikr),
                        isActive: store.state.isActive(dhikr),
                        index: index,
                        onSelect: { select(dhikr) },
                        onDelete: { delete(dhikr) }
                    )
                }

                // Reference note
                Text("حديث حسن – صحيح الترغيب والترهيب")
                    .font(AppFont.sans(12, .medium, relativeTo: .caption))
                    .foregroundColor(Theme.mutedForeground)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.secondary.opacity(0.4)))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Theme.border.opacity(0.3), lineWidth: 1)
                    )
                    .padding(.top, 8)
            }
            .padding(16)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
    }

    private func select(_ dhikr: Dhikr) {
        store.selectDhikr(id: dhikr.id)
        toasts.show("تم تغيير الذكر", description: "تم تصفير العداد للذكر الجديد", duration: 2)
    }

    private func delete(_ dhikr: Dhikr) {
        switch store.deleteDhikr(id: dhikr.id) {
        case .deleted:
            toasts.show("تم الحذف بنجاح")
        case .isActive:
            toasts.show("لا يمكن حذف الذكر النشط", style: .destructive)
        case .notFound:
            break
        }
    }
}

private struct DhikrCard: View {
    let dhikr: Dhikr
    let total: Int
    let isActive: Bool
    let index: Int
    let onSelect: () -> Void
    let onDelete: () -> Void

    @State var appeared = false

    var body: some View {
        let virtue = AppContent.virtues[dhikr.text]

        VStack(alignment: .leading, spacing: 0) {
            Text(dhikr.text)
                .font(AppFont.serif(20, relativeTo: .title3))
                .lineSpacing(6)
                .foregroundColor(Theme.foreground)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.trailing, 32) // `pl-8`: keeps clear of the badge on the left
                .padding(.bottom, 12)

            if let virtue {
                Theme.border.opacity(0.5)
                    .frame(height: 1)
                    .padding(.bottom, 12)

                HStack(alignment: .center, spacing: 6) {
                    Circle()
                        .fill(Theme.primary)
                        .frame(width: 6, height: 6)
                    Text(virtue.repetition)
                        .font(AppFont.sans(14, .semibold, relativeTo: .subheadline))
                        .foregroundColor(Theme.primary)
                }
                .padding(.bottom, 4)

                Text(virtue.virtue)
                    .font(AppFont.sans(14, .regular, relativeTo: .subheadline))
                    .lineSpacing(5)
                    .foregroundColor(Theme.mutedForeground)
                    .fixedSize(horizontal: false, vertical: true)

                // `text-xs text-muted-foreground/70 mt-3 text-left` – physical left = trailing in RTL
                (Text("المجموع: ") + Text(toArabicNumerals(total)))
                    .font(AppFont.sans(12, .regular, relativeTo: .caption))
                    .foregroundColor(Theme.mutedForeground.opacity(0.7))
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.top, 12)
            } else {
                (Text("المجموع: ")
                    + Text(toArabicNumerals(total))
                        .font(AppFont.sans(14, .bold, relativeTo: .subheadline))
                        .foregroundColor(Theme.foreground))
                    .font(AppFont.sans(14, .regular, relativeTo: .subheadline))
                    .foregroundColor(Theme.mutedForeground)
                    .padding(.top, 4)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(isActive ? Theme.primary.opacity(0.05) : Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(isActive ? Theme.primary : Theme.border.opacity(0.4), lineWidth: 1)
        )
        // Badge / delete button: top-left corner (`absolute top-3 left-3`) – trailing in RTL.
        .overlay(alignment: .topTrailing) {
            if isActive {
                LucideIcon(name: .check, size: 16)
                    .foregroundColor(Theme.primaryForeground)
                    .padding(4)
                    .background(Circle().fill(Theme.primary))
                    .tailwindShadow(.sm)
                    .padding(12)
                    .accessibilityHidden(true)
            } else if dhikr.isCustom {
                Button(action: onDelete) {
                    LucideIcon(name: .trash, size: 16)
                        .foregroundColor(Theme.mutedForeground)
                        .padding(6)
                        .frame(minWidth: 32, minHeight: 32)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .padding(6)
                .accessibilityLabel("حذف")
            }
        }
        .tailwindShadow(isActive ? .md : .sm)
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .onTapGesture(perform: onSelect)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 12)
        .onAppear {
            guard !appeared else { return }
            withAnimation(.easeOut(duration: 0.3).delay(Double(index) * 0.04)) { appeared = true }
        }
    }
}

/// "إضافة ذكر جديد"
private struct AddDhikrDialog: View {
    @EnvironmentObject var modals: ModalPresenter
    let onSave: (String) -> Void

    @State var text = ""
    @FocusState var focused: Bool

    private var isEmpty: Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        DialogCard(widthFraction: 0.9, padding: 24) {
            Text("إضافة ذكر جديد")
                .font(AppFont.serif(20, relativeTo: .title3))
                .foregroundColor(Theme.foreground)
                .frame(maxWidth: .infinity)

            TextField("اكتب الذكر هنا...", text: $text, axis: .vertical)
                .font(AppFont.serif(18, bold: false, relativeTo: .body))
                .foregroundColor(Theme.foreground)
                .lineLimit(3...6)
                .focused($focused)
                .padding(16)
                .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.secondary.opacity(0.3)))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(focused ? Theme.primary.opacity(0.5) : Theme.border, lineWidth: focused ? 2 : 1)
                )
                .contentShape(Rectangle())
                .onTapGesture { focused = true }
                .padding(.vertical, 16)
                .padding(.top, 16)

            // Phone layout of DialogFooter (flex-col-reverse): save on top, cancel below.
            VStack(spacing: 8) {
                DialogButton(title: "حفظ الذكر", kind: .primary, disabled: isEmpty) {
                    onSave(text)
                }
                DialogButton(title: "إلغاء", kind: .outline) {
                    modals.dismiss()
                }
            }
            .padding(.top, 16)
        }
    }
}

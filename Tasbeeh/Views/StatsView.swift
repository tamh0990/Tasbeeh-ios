import SwiftUI

/// Port of `pages/stats.tsx` – "الإحصائيات".
struct StatsView: View {
    @EnvironmentObject var store: TasbeehStore

    var body: some View {
        let state = store.state

        ScrollView {
            VStack(spacing: 24) {
                TotalCard(total: state.grandTotal)

                ChartCard(days: state.lastSevenDays())
                    .padding(.top, 8)

                MostUsedCard(items: state.mostUsed(limit: 3))
            }
            .padding(24)
        }
        .scrollIndicators(.hidden)
    }
}

/// "إجمالي التسبيحات" gradient card.
private struct TotalCard: View {
    let total: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                LucideIcon(name: .target, size: 20)
                Text("إجمالي التسبيحات")
                    .font(AppFont.sans(16, .medium, relativeTo: .body))
            }
            .foregroundColor(Theme.primaryForeground.opacity(0.8))

            Text(toArabicNumerals(total))
                .font(AppFont.serif(48, relativeTo: .largeTitle))
                .tracking(-1.2)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundColor(Theme.primaryForeground)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(24)
        .background(
            LinearGradient(colors: [Theme.primary, Theme.primary.opacity(0.8)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        // Award watermark: `absolute -right-10 -top-10 opacity-10 w-40 h-40` (right = leading in RTL)
        .overlay(alignment: .topLeading) {
            LucideIcon(name: .award, size: 160)
                .foregroundColor(Theme.primaryForeground)
                .opacity(0.1)
                .padding(.top, -40)
                .padding(.leading, -40)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Theme.primary.opacity(0.2), radius: 10, x: 0, y: 8)
        .accessibilityElement(children: .combine)
    }
}

/// "نشاط آخر ٧ أيام" – bar chart of the last 7 days (today highlighted in gold).
private struct ChartCard: View {
    let days: [TasbeehState.DayBucket]
    @State var selected: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                LucideIcon(name: .activity, size: 20)
                    .foregroundColor(Theme.accent)
                Text("نشاط آخر ٧ أيام")
                    .font(AppFont.sans(16, .bold, relativeTo: .body))
                    .foregroundColor(Theme.foreground)
            }
            .padding(.bottom, 24)

            BarChart(days: days, selected: $selected)
                .frame(height: 200)
                // The original rendered the chart left-to-right (oldest → today).
                .environment(\.layoutDirection, .leftToRight)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

private struct BarChart: View {
    let days: [TasbeehState.DayBucket]
    @Binding var selected: Int?

    let axisHeight: CGFloat = 30

    /// Recharts "nice" domain: step = ceil((max/4) / 10^k) * 10^k, top = ceil(max/step) * step.
    private var domainMax: Double {
        let maxValue = Double(days.map(\.count).max() ?? 0)
        guard maxValue > 0 else { return 1 }
        let rough = maxValue / 4
        let magnitude = pow(10, floor(log10(rough)))
        let step = max(1, ceil(rough / magnitude) * magnitude)
        return ceil(maxValue / step) * step
    }

    var body: some View {
        GeometryReader { proxy in
            let band = proxy.size.width / CGFloat(max(days.count, 1))
            let barWidth = band * 0.8
            let plotHeight = proxy.size.height - axisHeight

            ZStack(alignment: .topLeading) {
                ForEach(days) { day in
                    let x = CGFloat(day.id) * band
                    let height = CGFloat(Double(day.count) / domainMax) * plotHeight

                    // Tap cursor (`cursor={{ fill: secondary }}`)
                    if selected == day.id {
                        Rectangle()
                            .fill(Theme.secondary)
                            .frame(width: band, height: plotHeight)
                            .offset(x: x, y: 0)
                    }

                    if day.count > 0 {
                        RoundedRectangle(cornerRadius: min(6, barWidth / 2, height / 2), style: .continuous)
                            .fill(day.isToday ? Theme.accent : Theme.primary.opacity(0.6))
                            .frame(width: barWidth, height: max(height, 1))
                            .offset(x: x + (band - barWidth) / 2, y: plotHeight - max(height, 1))
                    }

                    Text(day.name)
                        .font(AppFont.sansFixed(12))
                        .foregroundColor(Theme.mutedForeground)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(width: band)
                        .offset(x: x, y: plotHeight + 8)

                    // Hit area for the whole column
                    Color.clear
                        .frame(width: band, height: proxy.size.height)
                        .contentShape(Rectangle())
                        .offset(x: x, y: 0)
                        .onTapGesture {
                            withAnimation(.easeOut(duration: 0.15)) {
                                selected = selected == day.id ? nil : day.id
                            }
                        }
                        .accessibilityElement()
                        .accessibilityLabel("\(day.name): \(toArabicNumerals(day.count)) تسبيحة")
                }

                if let index = selected, let day = days.first(where: { $0.id == index }) {
                    tooltip(for: day)
                        .fixedSize()
                        .frame(width: proxy.size.width, alignment: CGFloat(index) < CGFloat(days.count) / 2 ? .leading : .trailing)
                        .offset(y: 4)
                        .transition(.opacity)
                        .allowsHitTesting(false)
                }
            }
        }
    }

    private func tooltip(for day: TasbeehState.DayBucket) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(day.name)
                .font(AppFont.sans(14, .regular, relativeTo: .subheadline))
                .foregroundColor(Theme.mutedForeground)
            Text("\(toArabicNumerals(day.count)) تسبيحة")
                .font(AppFont.sans(18, .bold, relativeTo: .headline))
                .foregroundColor(Theme.foreground)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.border, lineWidth: 1))
        .tailwindShadow(.lg)
        .environment(\.layoutDirection, .rightToLeft)
    }
}

/// "الأكثر تكراراً" – top 3.
private struct MostUsedCard: View {
    let items: [TasbeehState.RankedDhikr]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("الأكثر تكراراً")
                .font(AppFont.sans(16, .bold, relativeTo: .body))
                .foregroundColor(Theme.foreground)
                .padding(.bottom, 16)

            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                HStack(spacing: 12) {
                    Text(toArabicNumerals(index + 1))
                        .font(AppFont.sansFixed(14, .bold))
                        .foregroundColor(Theme.secondaryForeground)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(Theme.secondary))

                    Text(item.dhikr.text)
                        .font(AppFont.serif(16, relativeTo: .body))
                        .foregroundColor(Theme.foreground)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: 200, alignment: .leading)

                    Spacer(minLength: 8)

                    Text(toArabicNumerals(item.total))
                        .font(AppFont.sans(14, .bold, relativeTo: .subheadline))
                        .foregroundColor(Theme.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Theme.primary.opacity(0.1)))
                }
                .padding(.vertical, 0)
                .padding(.bottom, index < items.count - 1 ? 16 : 0)
                .overlay(alignment: .bottom) {
                    if index < items.count - 1 {
                        Theme.border.opacity(0.5).frame(height: 1)
                    }
                }
                .padding(.top, index > 0 ? 16 : 0)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

extension View {
    /// `bg-card border border-border/50 rounded-3xl shadow-sm`
    func cardStyle() -> some View {
        self
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Theme.border.opacity(0.5), lineWidth: 1))
            .tailwindShadow(.sm)
    }
}

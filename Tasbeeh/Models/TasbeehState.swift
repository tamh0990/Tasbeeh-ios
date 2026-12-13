import Foundation

/// All app data and the rules that change it.
/// Pure Foundation (no SwiftUI/UIKit) so it is unit-testable anywhere.
/// Replaces the original Express + PostgreSQL API (server/routes.ts, server/storage.ts),
/// which did not exist on the phone – every screen of the old build depended on it.
struct TasbeehState: Codable, Equatable {
    var schemaVersion: Int = 1
    var adhkar: [Dhikr]
    var sessions: [TasbeehSession]
    var prefs: Preferences

    static func seeded() -> TasbeehState {
        let adhkar = AppContent.defaultAdhkar.enumerated().map { index, text in
            Dhikr(id: index + 1, text: text, isCustom: false, historicalCount: 0)
        }
        var state = TasbeehState(adhkar: adhkar, sessions: [], prefs: Preferences())
        state.ensureActiveDhikr()
        return state
    }

    // MARK: - Derived values

    /// `adhkar.find(a => a.id === prefs.activeDhikrId) || adhkar[0]`
    var activeDhikr: Dhikr? {
        adhkar.first { $0.id == prefs.activeDhikrId } ?? adhkar.first
    }

    func isActive(_ dhikr: Dhikr) -> Bool {
        prefs.activeDhikrId == dhikr.id
    }

    /// "المجموع" for a dhikr: its stored total plus the live counter when it is the active one
    /// (the home screen showed `historicalCount + currentCount`).
    func total(for dhikr: Dhikr) -> Int {
        dhikr.historicalCount + (activeDhikr?.id == dhikr.id ? prefs.currentCount : 0)
    }

    /// "إجمالي التسبيحات" on the statistics screen.
    var grandTotal: Int {
        adhkar.reduce(0) { $0 + total(for: $1) }
    }

    struct RankedDhikr: Equatable, Identifiable {
        let dhikr: Dhikr
        let total: Int
        var id: Int { dhikr.id }
    }

    /// "الأكثر تكراراً" – top 3 by total, stable order for ties (like JS Array.sort).
    func mostUsed(limit: Int = 3) -> [RankedDhikr] {
        let ranked = adhkar.enumerated()
            .map { pair -> (offset: Int, item: RankedDhikr) in
                (offset: pair.offset, item: RankedDhikr(dhikr: pair.element, total: total(for: pair.element)))
            }
            .sorted { lhs, rhs in
                lhs.item.total != rhs.item.total ? lhs.item.total > rhs.item.total : lhs.offset < rhs.offset
            }
        return Array(ranked.prefix(limit).map { $0.item })
    }

    struct DayBucket: Equatable, Identifiable {
        let id: Int          // 0 = six days ago … 6 = today
        let name: String
        let count: Int
        let isToday: Bool
    }

    /// "نشاط آخر ٧ أيام": the last 7 calendar days, oldest first, today last (labelled "اليوم").
    /// Counts come from saved sessions; today also includes the counter in progress.
    func lastSevenDays(now: Date = Date(), calendar: Calendar = .current) -> [DayBucket] {
        (0..<7).map { index in
            let daysAgo = 6 - index
            let date = calendar.date(byAdding: .day, value: -daysAgo, to: now) ?? now
            var count = sessions
                .filter { calendar.isDate($0.timestamp, inSameDayAs: date) }
                .reduce(0) { $0 + $1.count }
            if daysAgo == 0 { count += prefs.currentCount }
            let weekday = calendar.component(.weekday, from: date) // 1 = Sunday
            let name = daysAgo == 0 ? "اليوم" : AppContent.dayNames[(weekday - 1) % 7]
            return DayBucket(id: index, name: name, count: count, isToday: daysAgo == 0)
        }
    }

    // MARK: - Mutations

    /// Mirrors the original effect that selects the first dhikr when none is selected.
    mutating func ensureActiveDhikr() {
        if let id = prefs.activeDhikrId, adhkar.contains(where: { $0.id == id }) { return }
        prefs.activeDhikrId = adhkar.first?.id
    }

    struct TapResult: Equatable {
        let count: Int
        let isMilestone: Bool
    }

    /// One tap on the big button.
    @discardableResult
    mutating func tap() -> TapResult {
        prefs.currentCount += 1
        let count = prefs.currentCount
        return TapResult(count: count, isMilestone: prefs.milestoneAlertsEnabled && AppContent.milestones.contains(count))
    }

    /// "تصفير" confirmed: saves the current count as a session, then resets BOTH the counter
    /// and the active dhikr's total (as specified: "هل تريد تصفير العداد والمجموع الكلي؟").
    mutating func reset(now: Date = Date()) {
        if let active = activeDhikr {
            if prefs.currentCount > 0 {
                appendSession(dhikrId: active.id, count: prefs.currentCount, now: now)
            }
            if let index = adhkar.firstIndex(where: { $0.id == active.id }) {
                adhkar[index].historicalCount = 0
            }
        }
        prefs.currentCount = 0
    }

    /// Choosing a dhikr (from "تغيير الذكر" or the adhkar list) makes it active and starts the counter at 0.
    /// Fix vs. the original: the count in progress is kept – it is saved as a session and added to the
    /// previous dhikr's total – instead of being silently discarded (which left statistics at zero).
    mutating func selectDhikr(id: Int, now: Date = Date()) {
        guard adhkar.contains(where: { $0.id == id }) else { return }
        commitCurrentCount(now: now)
        prefs.activeDhikrId = id
        prefs.currentCount = 0
    }

    /// Adds a custom dhikr ("إضافة ذكر مخصص"). Returns nil for empty text.
    @discardableResult
    mutating func addCustomDhikr(text: String) -> Dhikr? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let dhikr = Dhikr(id: (adhkar.map(\.id).max() ?? 0) + 1, text: trimmed, isCustom: true, historicalCount: 0)
        adhkar.append(dhikr)
        return dhikr
    }

    enum DeleteResult: Equatable { case deleted, isActive, notFound }

    /// Deletes a custom dhikr. The active dhikr cannot be deleted ("لا يمكن حذف الذكر النشط").
    mutating func deleteDhikr(id: Int) -> DeleteResult {
        guard let index = adhkar.firstIndex(where: { $0.id == id }) else { return .notFound }
        if prefs.activeDhikrId == id { return .isActive }
        adhkar.remove(at: index)
        return .deleted
    }

    // MARK: - Helpers

    private mutating func commitCurrentCount(now: Date) {
        guard prefs.currentCount > 0, let active = activeDhikr,
              let index = adhkar.firstIndex(where: { $0.id == active.id }) else { return }
        appendSession(dhikrId: active.id, count: prefs.currentCount, now: now)
        adhkar[index].historicalCount += prefs.currentCount
        prefs.currentCount = 0
    }

    private mutating func appendSession(dhikrId: Int, count: Int, now: Date) {
        let id = (sessions.map(\.id).max() ?? 0) + 1
        sessions.append(TasbeehSession(id: id, dhikrId: dhikrId, count: count, timestamp: now))
    }
}

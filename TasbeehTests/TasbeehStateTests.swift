import XCTest
@testable import Tasbeeh

/// Behaviour checks for the rules ported from the original app (pages/*.tsx + server/routes.ts).
final class TasbeehStateTests: XCTestCase {

    func testSeedMatchesOriginalDefaults() {
        let state = TasbeehState.seeded()
        XCTAssertEqual(state.adhkar.map(\.text), [
            "سبحان الله", "الحمد لله", "الله أكبر", "لا إله إلا الله", "سبحان الله وبحمده", "سبحان الله العظيم",
        ])
        XCTAssertTrue(state.adhkar.allSatisfy { !$0.isCustom && $0.historicalCount == 0 })
        XCTAssertEqual(state.prefs.activeDhikrId, 1)
        XCTAssertEqual(state.prefs.currentCount, 0)
        XCTAssertTrue(state.prefs.vibrationEnabled)
        XCTAssertTrue(state.prefs.milestoneAlertsEnabled)
        XCTAssertEqual(state.prefs.theme, .system)
    }

    func testTapCountsAndFlagsMilestones() {
        var state = TasbeehState.seeded()
        var milestones: [Int] = []
        for _ in 1...120 {
            let result = state.tap()
            if result.isMilestone { milestones.append(result.count) }
        }
        XCTAssertEqual(state.prefs.currentCount, 120)
        XCTAssertEqual(milestones, [33, 66, 99, 100])
    }

    func testMilestonesCanBeTurnedOff() {
        var state = TasbeehState.seeded()
        state.prefs.milestoneAlertsEnabled = false
        for _ in 1...40 { XCTAssertFalse(state.tap().isMilestone) }
    }

    func testHomeTotalIsStoredTotalPlusLiveCounter() {
        var state = TasbeehState.seeded()
        state.adhkar[0].historicalCount = 10
        for _ in 1...5 { state.tap() }
        XCTAssertEqual(state.total(for: state.adhkar[0]), 15)
        XCTAssertEqual(state.total(for: state.adhkar[1]), 0)
    }

    func testResetSavesSessionAndClearsCounterAndTotal() {
        var state = TasbeehState.seeded()
        state.adhkar[0].historicalCount = 50
        for _ in 1...7 { state.tap() }
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        state.reset(now: now)
        XCTAssertEqual(state.prefs.currentCount, 0)
        XCTAssertEqual(state.adhkar[0].historicalCount, 0)
        XCTAssertEqual(state.sessions, [TasbeehSession(id: 1, dhikrId: 1, count: 7, timestamp: now)])
    }

    func testResetWithZeroCountSavesNoSession() {
        var state = TasbeehState.seeded()
        state.reset()
        XCTAssertTrue(state.sessions.isEmpty)
    }

    func testSelectingDhikrKeepsTheCountInProgress() {
        var state = TasbeehState.seeded()
        for _ in 1...12 { state.tap() }
        state.selectDhikr(id: 3)
        XCTAssertEqual(state.prefs.activeDhikrId, 3)
        XCTAssertEqual(state.prefs.currentCount, 0)
        XCTAssertEqual(state.adhkar[0].historicalCount, 12)
        XCTAssertEqual(state.sessions.count, 1)
        XCTAssertEqual(state.sessions.first?.count, 12)
        XCTAssertEqual(state.grandTotal, 12)
    }

    func testSelectingUnknownDhikrDoesNothing() {
        var state = TasbeehState.seeded()
        state.tap()
        state.selectDhikr(id: 999)
        XCTAssertEqual(state.prefs.activeDhikrId, 1)
        XCTAssertEqual(state.prefs.currentCount, 1)
    }

    func testAddCustomDhikrTrimsAndRejectsEmpty() {
        var state = TasbeehState.seeded()
        XCTAssertNil(state.addCustomDhikr(text: "   \n "))
        let added = state.addCustomDhikr(text: "  أستغفر الله ")
        XCTAssertEqual(added, Dhikr(id: 7, text: "أستغفر الله", isCustom: true, historicalCount: 0))
        XCTAssertEqual(state.adhkar.count, 7)
    }

    func testDeleteRules() {
        var state = TasbeehState.seeded()
        let custom = state.addCustomDhikr(text: "أستغفر الله")!
        state.selectDhikr(id: custom.id)
        XCTAssertEqual(state.deleteDhikr(id: custom.id), .isActive)
        state.selectDhikr(id: 1)
        XCTAssertEqual(state.deleteDhikr(id: custom.id), .deleted)
        XCTAssertEqual(state.deleteDhikr(id: custom.id), .notFound)
        XCTAssertFalse(state.adhkar.contains { $0.id == custom.id })
    }

    func testMostUsedTopThreeStableOrder() {
        var state = TasbeehState.seeded()
        state.adhkar[2].historicalCount = 30
        state.adhkar[4].historicalCount = 30
        state.adhkar[1].historicalCount = 5
        let top = state.mostUsed()
        XCTAssertEqual(top.map { $0.dhikr.id }, [3, 5, 2])
        XCTAssertEqual(top.map { $0.total }, [30, 30, 5])
    }

    func testLastSevenDays() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        // Sunday 2026-12-13 12:00 Riyadh
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 12))!
        var state = TasbeehState.seeded()
        state.sessions = [
            TasbeehSession(id: 1, dhikrId: 1, count: 33, timestamp: calendar.date(byAdding: .day, value: -1, to: now)!),
            TasbeehSession(id: 2, dhikrId: 1, count: 10, timestamp: calendar.date(byAdding: .day, value: -1, to: now)!),
            TasbeehSession(id: 3, dhikrId: 1, count: 99, timestamp: calendar.date(byAdding: .day, value: -6, to: now)!),
            TasbeehSession(id: 4, dhikrId: 1, count: 500, timestamp: calendar.date(byAdding: .day, value: -7, to: now)!),
        ]
        for _ in 1...4 { state.tap() }
        let days = state.lastSevenDays(now: now, calendar: calendar)
        XCTAssertEqual(days.map(\.name), ["الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت", "اليوم"])
        XCTAssertEqual(days.map(\.count), [99, 0, 0, 0, 0, 43, 4])
        XCTAssertEqual(days.map(\.isToday), [false, false, false, false, false, false, true])
    }

    func testArabicNumerals() {
        XCTAssertEqual(toArabicNumerals(0), "٠")
        XCTAssertEqual(toArabicNumerals(1234567890), "١٢٣٤٥٦٧٨٩٠")
        XCTAssertEqual(toArabicNumerals("1.0.0"), "١.٠.٠")
    }

    func testPreferencesDecodeWithMissingKeys() throws {
        let json = "{\"vibrationEnabled\": false}".data(using: .utf8)!
        let prefs = try JSONDecoder().decode(Preferences.self, from: json)
        XCTAssertFalse(prefs.vibrationEnabled)
        XCTAssertTrue(prefs.milestoneAlertsEnabled)
        XCTAssertNil(prefs.activeDhikrId)
        XCTAssertEqual(prefs.currentCount, 0)
        XCTAssertEqual(prefs.theme, .system)
    }

    func testStateFileRoundTripAndCorruptFileRecovery() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("state.json")

        let file = StateFile(url: url)
        XCTAssertNil(file.load())

        var state = TasbeehState.seeded()
        for _ in 1...3 { state.tap() }
        state.reset(now: Date(timeIntervalSince1970: 1_800_000_000))
        state.addCustomDhikr(text: "أستغفر الله")
        file.save(state)
        file.flush()
        XCTAssertEqual(StateFile(url: url).load(), state)

        try Data("not json".utf8).write(to: url)
        XCTAssertNil(StateFile(url: url).load())
        let leftovers = try FileManager.default.contentsOfDirectory(atPath: dir.path)
        XCTAssertTrue(leftovers.contains { $0.contains("unreadable") }, "corrupt file is kept aside, not deleted")
    }
}

import SwiftUI

/// The single source of truth for the UI. Wraps `TasbeehState` and saves every change to disk.
@MainActor
final class TasbeehStore: ObservableObject {
    @Published private(set) var state: TasbeehState

    private let file: StateFile

    init(file: StateFile = StateFile(url: StateFile.defaultLocation())) {
        self.file = file
        var loaded = file.load() ?? TasbeehState.seeded()
        if loaded.adhkar.isEmpty {
            loaded = TasbeehState.seeded()
        }
        loaded.ensureActiveDhikr()
        state = loaded
        file.save(loaded)
    }

    // MARK: Read

    var adhkar: [Dhikr] { state.adhkar }
    var prefs: Preferences { state.prefs }
    var activeDhikr: Dhikr? { state.activeDhikr }

    // MARK: Write

    private func mutate<T>(_ change: (inout TasbeehState) -> T) -> T {
        var copy = state
        let result = change(&copy)
        state = copy
        file.save(copy)
        return result
    }

    func tap() -> TasbeehState.TapResult {
        mutate { $0.tap() }
    }

    func reset() {
        mutate { $0.reset() }
    }

    func selectDhikr(id: Int) {
        mutate { $0.selectDhikr(id: id) }
    }

    @discardableResult
    func addCustomDhikr(text: String) -> Dhikr? {
        mutate { $0.addCustomDhikr(text: text) }
    }

    func deleteDhikr(id: Int) -> TasbeehState.DeleteResult {
        mutate { $0.deleteDhikr(id: id) }
    }

    func setVibration(_ enabled: Bool) {
        mutate { $0.prefs.vibrationEnabled = enabled }
    }

    func setMilestoneAlerts(_ enabled: Bool) {
        mutate { $0.prefs.milestoneAlertsEnabled = enabled }
    }

    func setTheme(_ theme: AppTheme) {
        mutate { $0.prefs.theme = theme }
    }

    /// Called when the app moves to the background so nothing queued is lost.
    func flush() {
        file.flush()
    }
}

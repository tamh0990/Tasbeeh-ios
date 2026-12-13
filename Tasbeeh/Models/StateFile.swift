import Foundation

/// Stores `TasbeehState` as a small JSON file in Application Support.
/// Writes are atomic and happen off the main thread so the tap button never waits on disk.
final class StateFile {
    let url: URL
    private let queue = DispatchQueue(label: "tasbeeh.state-file", qos: .utility)

    init(url: URL) {
        self.url = url
    }

    static func defaultLocation(fileManager: FileManager = .default) -> URL {
        let base = (try? fileManager.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                          appropriateFor: nil, create: true))
            ?? fileManager.temporaryDirectory
        return base.appendingPathComponent("tasbeeh-state.json")
    }

    private static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        return decoder
    }

    /// Returns nil when there is no file yet. An unreadable file is moved aside (never deleted)
    /// and nil is returned so the app starts with fresh defaults instead of crashing.
    func load() -> TasbeehState? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        do {
            let data = try Data(contentsOf: url)
            return try Self.makeDecoder().decode(TasbeehState.self, from: data)
        } catch {
            let backup = url.deletingPathExtension()
                .appendingPathExtension("unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: url, to: backup)
            NSLog("Tasbeeh: could not read saved data (%@); moved to %@", String(describing: error), backup.lastPathComponent)
            return nil
        }
    }

    /// Asynchronous, ordered, atomic save.
    func save(_ state: TasbeehState) {
        let target = url
        queue.async {
            Self.write(state, to: target)
        }
    }

    /// Blocks until every queued save has been written (used when the app goes to the background).
    func flush() {
        queue.sync {}
    }

    private static func write(_ state: TasbeehState, to target: URL) {
        do {
            let data = try makeEncoder().encode(state)
            try data.write(to: target, options: [.atomic])
        } catch {
            NSLog("Tasbeeh: failed to save data: %@", String(describing: error))
        }
    }
}

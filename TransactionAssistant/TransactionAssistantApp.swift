// TransactionAssistant

import SwiftUI
import SwiftData

@main
struct TransactionAssistantApp: App {
    let container: ModelContainer = Self.makeContainer()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(container)
    }

    /// Creates the model container, destroying the on-disk store if it is
    /// incompatible with the current schema (e.g. after a model migration).
    private static func makeContainer() -> ModelContainer {
        let schema = Schema([Transaction.self])
        let url = URL.applicationSupportDirectory.appending(path: "TransactionAssistant.store")
        let config = ModelConfiguration(schema: schema, url: url)

        do {
            return try ModelContainer(for: schema, configurations: config)
        } catch {
            // Schema mismatch or corrupted store — delete and start fresh.
            try? FileManager.default.removeItem(at: url)
            // Also remove associated WAL/SHM files.
            let walURL = url.appendingPathExtension("wal")
            let shmURL = url.appendingPathExtension("shm")
            try? FileManager.default.removeItem(at: walURL)
            try? FileManager.default.removeItem(at: shmURL)

            // Force-unwrap is appropriate here: if we can't create an empty
            // store, there is no recoverable path for the app.
            return try! ModelContainer(for: schema, configurations: config)
        }
    }
}

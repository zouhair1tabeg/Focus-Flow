import SwiftUI
import SwiftData
#if os(macOS)
import AppKit
#endif

@main
struct FocusFlowApp: App {
    let container: ModelContainer

    init() {
        do {
            // Configuration pour iCloud / CloudKit (Focus sur la robustesse)
            let config = ModelConfiguration(
                allowsSave: true,
                cloudKitDatabase: .automatic
            )
            container = try ModelContainer(for: TaskItem.self, Category.self, configurations: config)
            
            #if os(macOS)
            NSApplication.shared.setActivationPolicy(.regular)
            DispatchQueue.main.async {
                NSApp.activate(ignoringOtherApps: true)
            }
            #endif
        } catch {
            fatalError("Failed to initialize ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        // Fenêtre principale (iPhone & Mac)
        WindowGroup {
            ContentView()
        }
        .modelContainer(container)

        // Commande spécifique au Mac pour la barre de menu
        #if os(macOS)
        MenuBarExtra("Focus", systemImage: "target") {
            MenuBarView()
                .modelContainer(container)
        }
        .menuBarExtraStyle(.window) // Pour avoir une jolie fenêtre flottante
        #endif
    }
}


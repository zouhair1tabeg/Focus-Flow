import SwiftUI
import SwiftData
import CloudKit
import BackgroundTasks

#if os(macOS)
import AppKit
#endif

#if os(iOS)
class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        application.registerForRemoteNotifications()
        // subscribeToCloudKitChanges() // Désactivé temporairement pour éviter le crash si les entitlements sont manquants
        return true
    }
    
    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable : Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        print("Received silent push: \(userInfo)")
        completionHandler(.newData)
    }
    
    // ... rest of implementation kept but unused ...
    private func subscribeToCloudKitChanges() {
        let container = CKContainer.default()
        // ...
    }
}
#endif

@main
struct FocusFlowApp: App {
    #if os(iOS)
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    #endif
    
    let container: ModelContainer

    init() {
        do {
            let config = ModelConfiguration(
                allowsSave: true,
                cloudKitDatabase: .automatic
            )
            container = try ModelContainer(for: TaskItem.self, Category.self, PrayerRecord.self, UserProgress.self, configurations: config)
            
            #if os(macOS)
            NSApplication.shared.setActivationPolicy(.regular)
            DispatchQueue.main.async {
                NSApp.activate(ignoringOtherApps: true)
            }
            #endif
            
            // Initialize Notification Manager to set delegate
            _ = NotificationManager.shared
        } catch {
            fatalError("Failed to initialize ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(container)
        .environment(\.locale, Locale(identifier: "fr"))

        #if os(macOS)
        MenuBarExtra("Focus", systemImage: "target") {
            MenuBarView()
                .modelContainer(container)
                .environment(\.locale, Locale(identifier: "fr"))
        }
        .menuBarExtraStyle(.window)
        #endif
    }
}

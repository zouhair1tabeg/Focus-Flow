import AppIntents
import SwiftData
import Foundation

struct FocusShortcuts: AppShortcutsProvider {
    @AppShortcutsBuilder
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddTaskIntent(),
            phrases: [
                "Add a task in \(.applicationName)",
                "Create a new task with \(.applicationName)",
                "Add a \(.applicationName) task"
            ],
            shortTitle: "shortcut_short_title",
            systemImageName: "plus.circle"
        )
    }
}

struct AddTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "shortcut_title"
    static var description = IntentDescription("shortcut_description")
    
    @Parameter(title: "shortcut_parameter_title")
    var title: String
    
    @Parameter(title: "shortcut_parameter_priority", default: 2)
    var priority: Int
    
    init() {}
    
    init(title: String, priority: Int) {
        self.title = title
        self.priority = priority
    }
    
    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        // Create a temporary container for the intent if needed
        if #available(iOS 17.0, macOS 14.0, *) {
            do {
                let container = try ModelContainer(for: TaskItem.self, Category.self, PrayerRecord.self, UserProgress.self)
                let context = ModelContext(container)
                let newTask = TaskItem(title: title, priority: priority)
                context.insert(newTask)
                try? context.save()
                return .result(value: "shortcut_success_message \(title)")
            } catch {
                return .result(value: "shortcut_error_access")
            }
        } else {
            return .result(value: "shortcut_error_access")
        }
    }
}


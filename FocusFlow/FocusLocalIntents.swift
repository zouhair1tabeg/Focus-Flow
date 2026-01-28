import AppIntents
import SwiftData
import Foundation

struct ToggleTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Task Completion"
    static var description = IntentDescription("Marks a task as completed or incomplete.")

    @Parameter(title: "Task ID")
    var taskId: String

    init() {}
    
    init(taskId: String) {
        self.taskId = taskId
    }

    func perform() async throws -> some IntentResult {
        // Initialize ModelContainer manually for the Intent
        // Note: In a real app with App Groups, ensure the container points to the shared store.
        // Here we try to use the default configuration.
        guard let modelContainer = try? ModelContainer(for: TaskItem.self) else {
            return .result()
        }
        
        let context = ModelContext(modelContainer)
        
        // Convert String ID back to UUID
        guard let uuid = UUID(uuidString: taskId) else {
            return .result()
        }
        
        // Fetch the task
        let descriptor = FetchDescriptor<TaskItem>(
            predicate: #Predicate<TaskItem> { task in
                task.id == uuid
            }
        )
        
        if let tasks = try? context.fetch(descriptor), let task = tasks.first {
            task.isCompleted.toggle()
            try? context.save()
        }
        
        return .result()
    }
}

import AppIntents
import SwiftData
import Foundation

struct FocusShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddTaskIntent(),
            phrases: [
                "Ajouter une tâche dans \(.applicationName)",
                "Nouvelle tâche \(.applicationName)"
            ],
            shortTitle: "Ajouter Tâche",
            systemImageName: "plus.circle"
        )
    }
}

struct AddTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "Ajouter une tâche"
    static var description = IntentDescription("Crée une nouvelle tâche dans FocusFlow.")
    
    @Parameter(title: "Titre")
    var title: String
    
    @Parameter(title: "Priorité (1: Crucial, 2: Important)", default: 2)
    var priority: Int
    
    init() {}
    
    init(title: String, priority: Int) {
        self.title = title
        self.priority = priority
    }
    
    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        // Access the shared ModelContainer
        // Note: In a real app, you might need a dedicated ModelActor. 
        // For this context, accessing via the main app container pattern if feasible.
        // Assuming FocusFlowApp sets up the container, we might need a way to get it here.
        // Or we create a new container for the intent.
        
        guard let container = try? ModelContainer(for: TaskItem.self, Category.self, PrayerRecord.self, UserProgress.self) else {
            return .result(value: "Erreur: Impossible d'accéder aux données.")
        }
        
        let context = ModelContext(container)
        let newTask = TaskItem(title: title, priority: priority)
        context.insert(newTask)
        
        // Gamification: Add little XP for adding? (Optional, not in spec)
        
        try? context.save()
        
        return .result(value: "Tâche '\(title)' ajoutée !")
    }
}

import Foundation
import SwiftData

@Model
final class TaskItem {
    @Attribute(.unique) var id: UUID = UUID()
    var title: String = ""
    var details: String = ""
    var createdAt: Date = Date()
    var scheduledDate: Date = Date()
    var isCompleted: Bool = false
    var priority: Int = 2 // 1: Crucial, 2: Important, 3: Secondaire
    var estimatedDuration: Int? = 30 // En minutes (Optionnel)
    var hasTime: Bool = false
    
    @Relationship(inverse: \Category.tasks)
    var category: Category?

    init(title: String = "", details: String = "", priority: Int = 2, estimatedDuration: Int? = 30, scheduledDate: Date = Date(), hasTime: Bool = false) {
        self.id = UUID()
        self.title = title
        self.details = details
        self.createdAt = Date()
        self.scheduledDate = scheduledDate
        self.isCompleted = false
        self.priority = priority
        self.estimatedDuration = estimatedDuration
        self.hasTime = hasTime
    }
}

@Model
final class Category {
    @Attribute(.unique) var id: UUID = UUID()
    var name: String = ""
    var hexColor: String = "#007AFF"
    var tasks: [TaskItem]? = []

    init(name: String = "", hexColor: String = "#007AFF") {
        self.id = UUID()
        self.name = name
        self.hexColor = hexColor
        self.tasks = []
    }
}

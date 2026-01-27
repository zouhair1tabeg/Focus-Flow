import SwiftUI
import SwiftData

struct DailyReviewView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TaskItem.priority) private var tasks: [TaskItem]
    
    @State private var selectedDate: Date = Date()
    
    var filteredTasks: [TaskItem] {
        tasks.filter { Calendar.current.isDate($0.scheduledDate, inSameDayAs: selectedDate) }
    }
    
    var completedTasks: [TaskItem] {
        filteredTasks.filter { $0.isCompleted }
    }
    
    var incompleteTasks: [TaskItem] {
        filteredTasks.filter { !$0.isCompleted }
    }
    
    var body: some View {
        VStack {
            DatePicker("Bilan du :", selection: $selectedDate, displayedComponents: .date)
                .datePickerStyle(.compact)
                .padding()
            
            List {
                Section(header: Label("Tâches Terminées", systemImage: "checkmark.seal.fill").foregroundStyle(.green)) {
                    if completedTasks.isEmpty {
                        Text("Aucune tâche terminée.").font(.caption).foregroundStyle(.secondary)
                    } else {
                        ForEach(completedTasks) { task in
                            TaskReviewRow(task: task)
                        }
                    }
                }
                
                Section(header: Label("Tâches Non Terminées", systemImage: "exclamationmark.circle.fill").foregroundStyle(.orange)) {
                    if incompleteTasks.isEmpty {
                        Text("Toutes les tâches sont terminées !").font(.caption).foregroundStyle(.secondary)
                    } else {
                        ForEach(incompleteTasks) { task in
                            HStack {
                                TaskReviewRow(task: task)
                                Spacer()
                                Button("Reporter") {
                                    postponeTask(task)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Bilan du jour")
    }
    
    private func postponeTask(_ task: TaskItem) {
        if let nextDay = Calendar.current.date(byAdding: .day, value: 1, to: task.scheduledDate) {
            task.scheduledDate = nextDay
            try? modelContext.save()
        }
    }
}

struct TaskReviewRow: View {
    let task: TaskItem
    
    var body: some View {
        HStack {
            PriorityIndicator(priority: task.priority)
            VStack(alignment: .leading) {
                Text(task.title)
                    .font(.body)
                    .strikethrough(task.isCompleted)
                if !task.details.isEmpty {
                    Text(task.details)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
    }
}

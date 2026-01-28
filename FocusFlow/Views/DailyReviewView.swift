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

    var productivityScore: Double {
        let total = filteredTasks.count
        if total == 0 { return 0 }
        return Double(completedTasks.count) / Double(total)
    }
    
    var body: some View {
        VStack {
            DatePicker("Bilan du :", selection: $selectedDate, displayedComponents: .date)
                .datePickerStyle(.compact)
                .padding()
            
            // Analytics
            HStack {
                Spacer()
                VStack {
                    Gauge(value: productivityScore, in: 0...1) {
                        Text("Productivité")
                            .font(.caption)
                    } currentValueLabel: {
                        Text("\(Int(productivityScore * 100))%")
                            .font(.headline)
                    }
                    .gaugeStyle(.accessoryCircular)
                    .tint(productivityScore >= 0.8 ? .green : (productivityScore >= 0.5 ? .orange : .red))
                    .scaleEffect(1.5)
                    .padding()
                    
                    Text(productivityMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.bottom)
            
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
                                Menu("Reporter") {
                                    Button("Demain") {
                                        postponeTask(task, to: Calendar.current.date(byAdding: .day, value: 1, to: Date())!)
                                    }
                                    Divider()
                                    DatePicker(
                                        "Choisir une date",
                                        selection: Binding(
                                            get: { task.scheduledDate },
                                            set: { newDate in postponeTask(task, to: newDate) }
                                        ),
                                        in: Date()...,
                                        displayedComponents: .date
                                    )
                                    .labelsHidden()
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
    
    var productivityMessage: String {
        if productivityScore >= 0.8 { return "Excellent travail ! 🔥" }
        if productivityScore >= 0.5 { return "Pas mal, continue ! 💪" }
        return "Allez, courage ! 🚀"
    }
    
    private func postponeTask(_ task: TaskItem, to date: Date) {
        task.scheduledDate = date
        try? modelContext.save()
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

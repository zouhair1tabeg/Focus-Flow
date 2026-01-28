import SwiftUI
import SwiftData
#if canImport(UIKit)
import UIKit
#endif

struct TaskListView: View {
    let filter: String
    
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var tasks: [TaskItem]
    @Query private var userProgressRecords: [UserProgress]
    
    @State private var showingAddTask = false
    @State private var taskToDelete: TaskItem?
    @State private var showingDeleteAlert = false
    @State private var blockingTask: TaskItem?
    @State private var showingDependencyAlert = false
    
    // Calendar State
    @State private var selectedDate: Date = Date()

    var sortedTasks: [TaskItem] {
        let hour = Calendar.current.component(.hour, from: Date())
        
        return tasks.sorted { t1, t2 in
            // Always sort non-completed first
            if t1.isCompleted != t2.isCompleted {
                return !t1.isCompleted
            }
            
            // Smart Sort Logic
            // Morning (8h-12h): Crucial (Priority 1) First
            if hour >= 8 && hour < 12 {
                if t1.priority != t2.priority { return t1.priority < t2.priority }
            } 
            // Afternoon (12h-18h): Shortest Duration First
            else if hour >= 12 && hour < 18 {
                let d1 = t1.estimatedDuration ?? 999
                let d2 = t2.estimatedDuration ?? 999
                if d1 != d2 { return d1 < d2 }
            }
            
            // Fallback
            if t1.priority != t2.priority {
                return t1.priority < t2.priority
            }
            return t1.createdAt > t2.createdAt
        }
    }

    var filteredTasks: [TaskItem] {
        switch filter {
        case "Today":
            return sortedTasks.filter { Calendar.current.isDateInToday($0.scheduledDate) }
        case "Scheduled":
            return sortedTasks.filter {
                Calendar.current.isDate($0.scheduledDate, inSameDayAs: selectedDate)
            }
        case "Crucial":
            return sortedTasks.filter { $0.priority == 1 && !$0.isCompleted }
        case "All":
            return sortedTasks
        default:
            return sortedTasks.filter { $0.category?.name == filter }
        }
    }

    var body: some View {
        VStack {
            if filter == "Scheduled" {
                DatePicker(
                    "Select Date",
                    selection: $selectedDate,
                    displayedComponents: [.date]
                )
                .datePickerStyle(.graphical)
                .padding(.horizontal)
            }
            
            if filteredTasks.isEmpty {
                ContentUnavailableView {
                    Label("Rien de prévu ?", systemImage: "checklist")
                } description: {
                    Text(filter == "Scheduled" ? "Aucune tâche pour cette date." : "Reste focus. Ajoute une tâche pour commencer.")
                }
            } else {
                List {
                    ForEach(filteredTasks) { task in
                        HStack {
                            // Checkbox Button
                            Button(action: {
                                toggleTaskCompletion(task)
                            }) {
                                Image(systemName: task.isCompleted ? "checkmark.square.fill" : "square")
                                    .font(.title2)
                                    .foregroundStyle(task.isCompleted ? .gray : .accentColor)
                            }
                            .buttonStyle(.plain)
                            
                            NavigationLink(value: task) {
                                HStack {
                                    PriorityIndicator(priority: task.priority)
                                    VStack(alignment: .leading) {
                                        HStack {
                                            Text(task.title)
                                                .font(.headline)
                                                .strikethrough(task.isCompleted)
                                                .foregroundStyle(task.isCompleted ? .secondary : .primary)
                                            
                                            if task.hasTime {
                                                Text(task.scheduledDate, style: .time)
                                                    .font(.subheadline)
                                                    .foregroundStyle(task.scheduledDate < Date() && !task.isCompleted ? .red : .secondary)
                                            }
                                        }
                                        if !task.details.isEmpty {
                                            Text(task.details)
                                                .font(.caption)
                                                .lineLimit(1)
                                                .foregroundStyle(.secondary)
                                        }
                                        if let duration = task.estimatedDuration {
                                             Text("\(duration) mins")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                }
                            }
                            .disabled(task.isCompleted) // Optional: disable interaction if completed, or just style it
                        }
                        .opacity(task.isCompleted ? 0.6 : 1.0)
                        .contextMenu {
                            Button(task.isCompleted ? "Marquer comme non terminée" : "Marquer comme terminée") {
                                toggleTaskCompletion(task)
                            }
                            
                            Divider()
                            
                            Button(role: .destructive) {
                                taskToDelete = task
                                showingDeleteAlert = true
                            } label: {
                                Label("Supprimer", systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .leading) {
                             Button(action: {
                                toggleTaskCompletion(task)
                            }) {
                                Label(task.isCompleted ? "Uncomplete" : "Complete", systemImage: "checkmark")
                            }
                            .tint(task.isCompleted ? .gray : .green)
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                taskToDelete = task
                                showingDeleteAlert = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
                .refreshable {
                    try? modelContext.save()
                }
            }
        }
        .navigationTitle(filter)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { showingAddTask = true }) {
                    Label("Add Task", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddTask) {
            AddTaskView()
        }
        .navigationDestination(for: TaskItem.self) { task in
            TaskDetailView(task: task)
        }
        .alert("Supprimer la tâche ?", isPresented: $showingDeleteAlert, presenting: taskToDelete) { task in
            Button("Annuler", role: .cancel) { }
            Button("Supprimer", role: .destructive) {
                NotificationManager.shared.cancelNotification(for: task)
                modelContext.delete(task)
                try? modelContext.save()
            }
        } message: { task in
            Text("Voulez-vous vraiment supprimer '\(task.title)' ?")
        }
        .alert("Tâche Bloquée", isPresented: $showingDependencyAlert, presenting: blockingTask) { task in
            Button("OK", role: .cancel) { }
        } message: { task in
            Text("Impossible de terminer '\(task.title)' car certaines sous-tâches ne sont pas terminées.")
        }
    }
    
    private func toggleTaskCompletion(_ task: TaskItem) {
#if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred()
#else
        // Fallback for platforms without UIKit. Do nothing synchronously to avoid async in non-async context.
        if #available(iOS 17.0, macOS 14.0, watchOS 10.0, tvOS 17.0, *) {
            // In the future, consider using sensoryFeedback where available in a SwiftUI context.
            _ = ()
        }
#endif
        
        // Dependency Check
        if !task.isCompleted { // User is trying to complete
            if let subTasks = task.subTasks, !subTasks.isEmpty {
                 if !subTasks.allSatisfy({ $0.isCompleted }) {
                     blockingTask = task
                     showingDependencyAlert = true
                     return
                 }
            }
        }

        withAnimation {
            task.isCompleted.toggle()
        }
        
        if task.isCompleted {
            NotificationManager.shared.cancelNotification(for: task)
            // Gamification: Award XP
            if let progress = userProgressRecords.first {
                GamificationManager.shared.completeTask(task: task, userProgress: progress)
            }
        }
        
        try? modelContext.save()
    }
}

struct PriorityIndicator: View {
    let priority: Int
    
    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 10, height: 10)
    }
    
    var color: Color {
        switch priority {
        case 1: return .red
        case 2: return .orange
        case 3: return .blue
        default: return .gray
        }
    }
}


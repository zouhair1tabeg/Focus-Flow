import SwiftUI
import SwiftData

struct TaskListView: View {
    let filter: String
    
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var tasks: [TaskItem]
    
    var sortedTasks: [TaskItem] {
        tasks.sorted { t1, t2 in
            if t1.isCompleted != t2.isCompleted {
                return !t1.isCompleted
            }
            if t1.priority != t2.priority {
                return t1.priority < t2.priority
            }
            return t1.createdAt > t2.createdAt
        }
    }
    
    @State private var showingAddTask = false
    @State private var taskToDelete: TaskItem?
    @State private var showingDeleteAlert = false

    var filteredTasks: [TaskItem] {
        switch filter {
        case "Today":
            return sortedTasks.filter { Calendar.current.isDateInToday($0.scheduledDate) }
        case "Scheduled":
            return sortedTasks.filter { 
                Calendar.current.startOfDay(for: $0.scheduledDate) > Calendar.current.startOfDay(for: Date()) && !$0.isCompleted 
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
        Group {
            if filteredTasks.isEmpty {
                ContentUnavailableView {
                    Label("Rien de prévu ?", systemImage: "checklist")
                } description: {
                    Text("Reste focus. Ajoute une tâche pour commencer.")
                }
            } else {
                List {
                    ForEach(filteredTasks) { task in
                        NavigationLink(value: task) {
                            HStack {
                                PriorityIndicator(priority: task.priority)
                                VStack(alignment: .leading) {
                                    Text(task.title)
                                        .font(.headline)
                                        .strikethrough(task.isCompleted)
                                    if !task.details.isEmpty {
                                        Text(task.details)
                                            .font(.caption)
                                            .lineLimit(1)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                if task.isCompleted {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                }
                            }
                        }
                        .contextMenu {
                            Button(task.isCompleted ? "Marquer comme non terminée" : "Marquer comme terminée") {
                                task.isCompleted.toggle()
                                try? modelContext.save()
                            }
                            
                            Divider()
                            
                            Button(role: .destructive) {
                                taskToDelete = task
                                showingDeleteAlert = true
                            } label: {
                                Label("Supprimer", systemImage: "trash")
                            }
                        }
                        .swipeActions {
                            Button(task.isCompleted ? "Uncomplete" : "Complete") {
                                task.isCompleted.toggle()
                                try? modelContext.save()
                            }
                            .tint(task.isCompleted ? .gray : .green)
                            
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
                modelContext.delete(task)
                try? modelContext.save()
            }
        } message: { task in
            Text("Voulez-vous vraiment supprimer '\(task.title)' ?")
        }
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

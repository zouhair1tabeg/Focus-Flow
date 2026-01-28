import SwiftUI
import SwiftData

struct DailyPlanView: View {
    let date: Date
    
    @Environment(\.modelContext) private var modelContext
    @Query private var dailyTasks: [TaskItem]
    @Query private var userProgressRecords: [UserProgress]
    
    @State private var showingAddTask = false
    @State private var taskToDelete: TaskItem?
    @State private var showingDeleteAlert = false
    
    init(date: Date) {
        self.date = date
        let startOfDay = Calendar.current.startOfDay(for: date)
        let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay)!
        
        let predicate = #Predicate<TaskItem> { task in
            task.scheduledDate >= startOfDay && task.scheduledDate < endOfDay
        }
        
        _dailyTasks = Query(filter: predicate, sort: \TaskItem.createdAt)
    }
    
    var body: some View {
        List {
            if dailyTasks.isEmpty {
                 ContentUnavailableView {
                    Label("Aucune tâche", systemImage: "list.clipboard")
                } description: {
                    Text("Aucune tâche prévue pour le \(date.formatted(date: .abbreviated, time: .omitted))")
                }
            } else {
                ForEach(dailyTasks) { task in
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
                        
                        NavigationLink(destination: TaskDetailView(task: task)) {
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
                                }
                                Spacer()
                            }
                        }
                    }
                    .opacity(task.isCompleted ? 0.6 : 1.0)
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            taskToDelete = task
                            showingDeleteAlert = true
                        } label: {
                            Label("Supprimer", systemImage: "trash")
                        }
                    }
                }
            }
        }
        .navigationTitle("Tâches du \(date.formatted(date: .abbreviated, time: .omitted))")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { showingAddTask = true }) {
                    Label("Add Task", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddTask) {
            AddTaskView(date: date)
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
    }
    
    private func toggleTaskCompletion(_ task: TaskItem) {
        #if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred()
        #else
        // Fallback or ignore
        #endif
        
        withAnimation {
            task.isCompleted.toggle()
        }
        
        if task.isCompleted {
            NotificationManager.shared.cancelNotification(for: task)
            // Gamification
            if let progress = userProgressRecords.first {
                GamificationManager.shared.completeTask(task: task, userProgress: progress)
            }
        }
        
        try? modelContext.save()
    }
}

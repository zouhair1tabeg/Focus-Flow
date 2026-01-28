import SwiftUI
import SwiftData

struct AddTaskView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss // Pour fermer la fenêtre
    
    var initialDate: Date? // Optional initial date
    
    // États pour le formulaire
    @State private var title: String = ""
    @State private var details: String = ""
    @State private var priority: Int = 2
    @State private var hasDuration: Bool = true
    @State private var duration: Int = 30
    @State private var scheduledDate: Date = Date()
    @State private var hasTime: Bool = false
    
    @FocusState private var isTitleFocused: Bool // Pour gérer le focus sur Mac
    
    // Custom init to handle the optional date
    init(date: Date? = nil) {
        self.initialDate = date
        // Note: we can't assign to @State property wrapper directly in init easily without using _scheduledDate = State(initialValue: ...)
        // A cleaner SwiftUI way is to use onAppear to set it if needed, or initialize the State backing storage:
        if let date = date {
            _scheduledDate = State(initialValue: date)
        }
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text("add_task_header")
                .font(.headline)
            
            VStack(alignment: .leading) {
                Text("add_task_label_title")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("add_task_placeholder_title", text: $title)
                    .textFieldStyle(.roundedBorder)
                    .focused($isTitleFocused)
                
                Text("add_task_label_details")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 5)
                TextField("add_task_placeholder_details", text: $details)
                    .textFieldStyle(.roundedBorder)
            }
            
            VStack(alignment: .leading) {
                Text("add_task_label_priority")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Picker("", selection: $priority) {
                    Text("🔴 priority_crucial").tag(1)
                    Text("🟠 priority_important").tag(2)
                    Text("🔵 priority_secondary").tag(3)
                }
                .pickerStyle(.segmented)
            }
            
            HStack {
                Toggle("add_task_toggle_duration", isOn: $hasDuration)
                    .labelsHidden()
                    
                if hasDuration {
                    Stepper("\(duration) unit_minutes", value: $duration, in: 5...120, step: 5)
                } else {
                    Text("add_task_duration_none")
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                HStack { // Changed to HStack for better layout of time toggle
                    Toggle("add_task_toggle_time", isOn: $hasTime)
                        .labelsHidden()
                    
                    DatePicker("add_task_label_date", selection: $scheduledDate, displayedComponents: hasTime ? [.date, .hourAndMinute] : .date)
                        .labelsHidden()
                }
            }
            
            Spacer()
            
            HStack {
                Button("add_task_button_cancel") {
                    dismiss()
                }
                .keyboardShortcut(.escape, modifiers: [])
                
                Spacer()
                
                Button("add_task_button_save") {
                    addNewTask()
                }
                .buttonStyle(.borderedProminent)
                .disabled(title.isEmpty)
                .keyboardShortcut(.return, modifiers: [])
            }
        }
        .padding()
        .frame(width: 400, height: 450)
        .onAppear {
            // Un petit délai assure que la fenêtre est bien prête à recevoir le focus
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                isTitleFocused = true
            }
        }
    }
    
    private func addNewTask() {
        print("DEBUG: Creation tâche: \(title)")
        let newTask = TaskItem(
            title: title,
            details: details,
            priority: priority,
            estimatedDuration: hasDuration ? duration : nil,
            scheduledDate: scheduledDate,
            hasTime: hasTime
        )
        modelContext.insert(newTask)
        do {
            try modelContext.save()
            print("DEBUG: Sauvegarde OK")
            
            if hasTime {
                NotificationManager.shared.scheduleNotification(for: newTask)
            }
            
            dismiss()
        } catch {
            print("DEBUG: Erreur: \(error)")
        }
    }
}

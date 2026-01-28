import SwiftUI
import SwiftData

struct TaskDetailView: View {
    @Bindable var task: TaskItem
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var showingDeleteAlert = false

    var body: some View {
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Modifier la Tâche")
                    .font(.title2)
                    .bold()
                
                TextField("Titre", text: $task.title)
                    .textFieldStyle(.roundedBorder)
                    .font(.headline)
                
                Text("Détails")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextEditor(text: $task.details)
                    .frame(height: 100)
                    .padding(4)
#if os(macOS)
                    .background(Color(NSColor.textBackgroundColor))
#else
                    .background(Color(UIColor.secondarySystemBackground))
#endif
                    .cornerRadius(5)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                    )
            }
            
            VStack(alignment: .leading, spacing: 5) {
                Text("Priorité")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Picker("", selection: $task.priority) {
                    Text("🔴 Crucial").tag(1)
                    Text("🟠 Important").tag(2)
                    Text("🔵 Secondaire").tag(3)
                }
                .pickerStyle(.segmented)
            }
            
            HStack {
                Text("Durée estimée")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Stepper("\((task.estimatedDuration ?? 0)) min", value: Binding(
                    get: { task.estimatedDuration ?? 30 },
                    set: { task.estimatedDuration = $0 }
                ), in: 5...480, step: 5)
            }
            
            Spacer()
            
            HStack {
                Button(role: .destructive) {
                    showingDeleteAlert = true
                } label: {
                    Label("Supprimer", systemImage: "trash")
                }
                .buttonStyle(.bordered)
                
                Spacer()
                
                Button("Fermer") {
                    try? modelContext.save()
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .frame(minWidth: 450, minHeight: 500)
        .alert("Supprimer cette tâche ?", isPresented: $showingDeleteAlert) {
            Button("Annuler", role: .cancel) { }
            Button("Supprimer", role: .destructive) {
                modelContext.delete(task)
                try? modelContext.save()
                dismiss()
            }
        } message: {
            Text("Cette action est irréversible.")
        }
    }
}

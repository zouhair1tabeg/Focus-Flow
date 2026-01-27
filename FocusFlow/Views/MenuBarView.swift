import SwiftUI
import SwiftData
#if os(macOS)
import AppKit
#endif

struct MenuBarView: View {
    @Environment(\.modelContext) private var modelContext
    // On récupère la tâche la plus prioritaire non terminée
    @Query(filter: #Predicate<TaskItem> { !$0.isCompleted && $0.priority == 1 },
           sort: [SortDescriptor(\TaskItem.createdAt, order: .forward)])
    private var urgentTasks: [TaskItem]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let task = urgentTasks.first {
                Text("Focus Actuel :")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Text(task.title)
                    .font(.headline)
                
                Button("Terminer la tâche") {
                    task.isCompleted = true
                    try? modelContext.save()
                }
                .buttonStyle(.borderedProminent)
            } else {
                Text("Aucun focus urgent.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Divider()
            
            #if os(macOS)
            Button("Quitter FocusFlow") {
                NSApp?.terminate(nil)
            }
            .keyboardShortcut("q")
            #endif
        }
        .padding()
        .frame(width: 220)
    }
}

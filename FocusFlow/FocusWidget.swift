import WidgetKit
import SwiftUI
import SwiftData

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), urgentTask: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        let entry = SimpleEntry(date: Date(), urgentTask: nil)
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        let entry = fetchUrgentTaskEntry()
        let timeline = Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(3600)))
        completion(timeline)
    }
    
    private func fetchUrgentTaskEntry() -> SimpleEntry {
        // SwiftData in Widgets requires a shared container (App Group)
        // This is a skeleton logic demonstrating the fetch
        let descriptor = FetchDescriptor<TaskItem>(
            predicate: #Predicate<TaskItem> { task in
                task.priority == 1 && !task.isCompleted
            },
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )
        
        do {
            // Placeholder: In a real app, you would initialize the ModelContainer here
            // using the same configurations as the main app.
            // let container = try ModelContainer(for: TaskItem.self)
            // let tasks = try container.mainContext.fetch(descriptor)
            // return SimpleEntry(date: Date(), urgentTask: tasks.first)
            return SimpleEntry(date: Date(), urgentTask: nil) 
        } catch {
            return SimpleEntry(date: Date(), urgentTask: nil)
        }
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let urgentTask: TaskItem?
}

struct FocusWidgetEntryView : View {
    var entry: Provider.Entry

    var body: some View {
        VStack(alignment: .leading) {
            Text("Focus actuel")
                .font(.caption)
                .bold()
                .foregroundStyle(.secondary)
            
            Spacer()
            
            if let task = entry.urgentTask {
                HStack(alignment: .top) {
                    Circle()
                        .fill(.red)
                        .frame(width: 8, height: 8)
                        .padding(.top, 4)
                    
                    VStack(alignment: .leading) {
                        Text(task.title)
                            .font(.headline)
                            .lineLimit(2)
                        
                        Text("\(task.estimatedDuration) min")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                Text("Libre ! Profite pour planifier.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .italic()
            }
            
            Spacer()
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

struct FocusWidget: Widget {
    let kind: String = "FocusWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            FocusWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Focus actuel")
        .description("Affiche votre tâche la plus urgente.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

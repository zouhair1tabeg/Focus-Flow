import WidgetKit
import SwiftUI
import SwiftData
#if canImport(ActivityKit)
import ActivityKit
#endif
import AppIntents

// MARK: - Timeline Provider
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), urgentTask: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        // Mock data for snapshot
        let entry = SimpleEntry(date: Date(), urgentTask: nil)
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        let entry = fetchUrgentTaskEntry()
        // Refresh every 15 minutes or when data changes (handled by WidgetCenter.reloadAllTimelines in App)
        let timeline = Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(900)))
        completion(timeline)
    }
    
    @MainActor
    private func fetchUrgentTaskEntry() -> SimpleEntry {
        // SwiftData Fetch Logic
        // Note: For a Widget Extension to see the Main App's data, they MUST share an App Group.
        // Assuming App Group setup or shared container is configured correctly in ModelContainer.
        // Falls back to nil if not setup, preventing crash.
        
        do {
            let config = ModelConfiguration(cloudKitDatabase: .automatic)
            let container = try ModelContainer(for: TaskItem.self, configurations: config)
            let descriptor = FetchDescriptor<TaskItem>(
                predicate: #Predicate<TaskItem> { task in
                    task.priority == 1 && !task.isCompleted
                },
                sortBy: [SortDescriptor(\.createdAt, order: .forward)]
            )
            let tasks = try container.mainContext.fetch(descriptor)
            return SimpleEntry(date: Date(), urgentTask: tasks.first)
        } catch {
            return SimpleEntry(date: Date(), urgentTask: nil)
        }
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let urgentTask: TaskItem?
}

// MARK: - Home Screen Widget View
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
                    // Interactive Button (iOS 17+)
                    Button(intent: ToggleTaskIntent(taskId: task.id.uuidString)) {
                        Image(systemName: "circle")
                            .font(.title2)
                            .foregroundStyle(.red)
                    }
                    .buttonStyle(.plain)
                    
                    VStack(alignment: .leading) {
                        Text(task.title)
                            .font(.headline)
                            .lineLimit(2)
                        
                        if let dur = task.estimatedDuration {
                            Text("\(dur) min")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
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

#if canImport(ActivityKit) && (os(iOS))
// MARK: - Live Activity View
struct FocusActivityView: View {
    let context: ActivityViewContext<FocusFlowActivityAttributes>
    
    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("En cours : \(context.state.taskTitle)")
                    .font(.headline)
                    .foregroundStyle(.white)
                
                if let endDate = context.state.endDate {
                    Text(timerInterval: Date()...endDate, countsDown: true)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                        .monospacedDigit()
                }
            }
            
            Spacer()
            
            Button(intent: ToggleTaskIntent(taskId: context.attributes.taskID.uuidString)) {
                Label("Terminer", systemImage: "checkmark")
                    .padding(8)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .foregroundStyle(.white)
        }
        .padding()
        .activityBackgroundTint(Color.black.opacity(0.8))
        .activitySystemActionForegroundColor(Color.white)
    }
}

// MARK: - Widget Definitions
struct FocusLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusFlowActivityAttributes.self) { context in
            // Lock Screen
            FocusActivityView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.state.taskTitle, systemImage: "target")
                        .font(.caption)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if let endDate = context.state.endDate {
                        Text(timerInterval: Date()...endDate, countsDown: true)
                            .monospacedDigit()
                            .font(.caption)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Button(intent: ToggleTaskIntent(taskId: context.attributes.taskID.uuidString)) {
                        Text("Terminer")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.green)
                }
            } compactLeading: {
                Image(systemName: "target")
                    .foregroundStyle(.red)
            } compactTrailing: {
                if let endDate = context.state.endDate {
                    Text(timerInterval: Date()...endDate, countsDown: true)
                        .monospacedDigit()
                        .frame(width: 40)
                } else {
                    Text("...")
                }
            } minimal: {
                Image(systemName: "target")
            }
        }
    }
}
#endif

// MARK: - Widget Definitions

struct FocusWidget: Widget {
    let kind: String = "FocusWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            FocusWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Focus actuel")
        .description("Affiche et permet de cocher votre tâche la plus urgente.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Bundle

// PROVISOIRE : L'attribut @main est commenté pour permettre à l'application principale de compiler.
// CAUSE : Ce fichier est inclus dans la cible "FocusFlow" (App) par erreur, créant un conflit avec FocusFlowApp.swift.
// SOLUTION : Dans Xcode, décochez "FocusFlow" pour ce fichier et cochez "FocusWidgetExtension". Une fois fait, décommentez la ligne ci-dessous.
// @main
struct FocusWidgetsBundle: WidgetBundle {
    var body: some Widget {
        FocusWidget()
        #if canImport(ActivityKit) && (os(iOS))
        FocusLiveActivity()
        #endif
    }
}



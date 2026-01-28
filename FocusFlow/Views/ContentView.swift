import SwiftUI

struct ContentView: View {
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    @State private var selectedFilter: String? = "Today"
    
    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            SidebarView(selectedFilter: $selectedFilter)
        } detail: {
            NavigationStack {
                if let filter = selectedFilter {
                    if filter == "Review" {
                        DailyReviewView()
                    } else if filter == "Settings" {
                        CategorySettingsView()
                    } else if filter == "Scheduled" {
                        CalendarView()
                    } else if filter == "Prayers" {
                        PrayerScheduleView()
                    } else if filter == "Analytics" {
                        AnalyticsView()
                    } else {
                        TaskListView(filter: filter)
                    }
                } else {
                    Text("Select a filter")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

import SwiftUI
import SwiftData

struct CalendarView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var tasks: [TaskItem]
    
    @State private var currentMonth: Date = Date()
    @State private var selectedDate: Date? = nil
    
    private let calendar = Calendar.current
    private let daysOfWeek = ["Lun", "Mar", "Mer", "Jeu", "Ven", "Sam", "Dim"]
    
    var body: some View {
        #if os(macOS)
        HSplitView {
            calendarContent
                .frame(minWidth: 300, maxWidth: .infinity, maxHeight: .infinity)
            
            if let date = selectedDate {
                DailyPlanView(date: date)
                    .frame(minWidth: 300, maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ContentUnavailableView("Aucune date sélectionnée", systemImage: "calendar")
                    .frame(minWidth: 300, maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        #else
        NavigationStack {
            calendarContent
                .navigationDestination(item: $selectedDate) { date in
                    DailyPlanView(date: date)
                }
        }
        #endif
    }
    
    var calendarContent: some View {
        VStack {
            // Month Navigation
            HStack {
                Button(action: { changeMonth(by: -1) }) {
                    Image(systemName: "chevron.left")
                }
                Spacer()
                Text(monthYearString(from: currentMonth))
                    .font(.title2)
                    .fontWeight(.bold)
                Spacer()
                Button(action: { changeMonth(by: 1) }) {
                    Image(systemName: "chevron.right")
                }
            }
            .padding()
            
            // Days of Week Header
            HStack {
                ForEach(daysOfWeek, id: \.self) { day in
                    Text(day)
                        .font(.caption)
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                }
            }
            
            // Calendar Grid
            let days = daysInMonth()
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 15) {
                // Empty slots for start of month
                ForEach(0..<startingDayOffset(), id: \.self) { _ in
                    Text("")
                        .frame(maxWidth: .infinity)
                }
                
                ForEach(days, id: \.self) { date in
                    CalendarDayCell(
                        date: date,
                        isToday: calendar.isDateInToday(date),
                        isSelected: calendar.isDate(date, inSameDayAs: selectedDate ?? Date.distantPast),
                        hasTask: hasTask(on: date)
                    )
                    .onTapGesture {
                        selectedDate = date
                    }
                }
            }
            .padding()
            
            Spacer()
        }
        .navigationTitle("Calendrier")
    }
    
    // MARK: - Helpers
    
    private func monthYearString(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date).capitalized
    }
    
    private func changeMonth(by value: Int) {
        if let newMonth = calendar.date(byAdding: .month, value: value, to: currentMonth) {
            currentMonth = newMonth
        }
    }
    
    private func daysInMonth() -> [Date] {
        guard let range = calendar.range(of: .day, in: .month, for: currentMonth),
              let firstDay = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth)) else {
            return []
        }
        
        return range.compactMap { day -> Date? in
            calendar.date(byAdding: .day, value: day - 1, to: firstDay)
        }
    }
    
    private func startingDayOffset() -> Int {
        guard let firstDay = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth)) else {
            return 0
        }
        return (calendar.component(.weekday, from: firstDay) - 2 + 7) % 7
    }
    
    private func hasTask(on date: Date) -> Bool {
        tasks.contains { calendar.isDate($0.scheduledDate, inSameDayAs: date) }
    }
}

struct CalendarDayCell: View {
    let date: Date
    let isToday: Bool
    let isSelected: Bool
    let hasTask: Bool
    
    var body: some View {
        VStack(spacing: 4) {
            Text("\(Calendar.current.component(.day, from: date))")
                .font(.body)
                .fontWeight((isSelected || isToday) ? .bold : .regular)
                .foregroundStyle(isSelected ? .white : (isToday ? .blue : .primary))
                .frame(width: 30, height: 30)
                .background(
                    Group {
                        if isSelected {
                            Circle().fill(Color.orange) // Selected color (Orange)
                        } else if isToday {
                            Circle().stroke(Color.blue, lineWidth: 1) // Today indicator (Blue ring)
                        }
                    }
                )
            
            if hasTask {
                Circle()
                    .fill(isSelected ? .white : (isToday ? .blue : Color.accentColor))
                    .frame(width: 5, height: 5)
            } else {
                Circle()
                    .fill(Color.clear)
                    .frame(width: 5, height: 5)
            }
        }
        .contentShape(Rectangle())
    }
}

import SwiftUI
import SwiftData
import Charts

struct AnalyticsView: View {
    @Query(sort: \TaskItem.createdAt) private var tasks: [TaskItem]
    
    var body: some View {
        ScrollView {
            VStack(spacing: 30) {
                // 1. Heatmap (Weekly)
                VStack(alignment: .leading) {
                    Text("analytics_heatmap_title_weekly")
                        .font(.headline)
                    HeatmapView(tasks: tasks, days: 7)
                        .frame(height: 100)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(12)
                
                // 2. Velocity
                VStack(alignment: .leading) {
                    Text("analytics_velocity_title")
                        .font(.headline)
                    VelocityChartView(tasks: tasks)
                        .frame(height: 250)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(12)
                
                // 3. Export PDF
                Button(action: exportPDF) {
                    Label("analytics_export_button", systemImage: "doc.text.fill")
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .navigationTitle("Analyses")
        #if os(iOS)
        .sheet(isPresented: $showShareSheet) {
            if let url = pdfURL {
                ShareSheet(activityItems: [url])
            }
        }
        #endif
        .alert("analytics_alert_empty_title", isPresented: $showEmptyAlert) {
            Button("generic_ok", role: .cancel) { }
        } message: {
            Text("analytics_alert_empty_message")
        }
    }
    
    @State private var pdfURL: URL?
    @State private var showShareSheet = false
    @State private var showEmptyAlert = false

    func exportPDF() {
        if tasks.isEmpty {
            showEmptyAlert = true
            return
        }
        
        // Force French for Report
        let reportLocale = Locale(identifier: "fr")
        let reportView = WeeklyReportView(tasks: tasks)
            .environment(\.locale, reportLocale)
            
        let renderer = ImageRenderer(content: reportView)
        renderer.proposedSize = ProposedViewSize(width: 595, height: 842)
        
        let url = URL.documentsDirectory.appending(path: "FocusFlow_Weekly_Report.pdf")
        
        renderer.render { size, context in
            var box = CGRect(x: 0, y: 0, width: 595, height: 842) // A4
            guard let pdf = CGContext(url as CFURL, mediaBox: &box, nil) else { return }
            
            pdf.beginPDFPage(nil)
            context(pdf)
            pdf.endPDFPage()
            pdf.closePDF()
        }
        
        pdfURL = url
        #if os(iOS)
        showShareSheet = true
        #elseif os(macOS)
        NSWorkspace.shared.activateFileViewerSelecting([url])
        #endif
    }
}

struct WeeklyReportView: View {
    let tasks: [TaskItem]
    
    var body: some View {
        VStack(spacing: 30) {
            Text("analytics_report_title")
                .font(.largeTitle)
                .bold()
                .padding(.top, 40)
            
            Text("analytics_generated_on \(Date().formatted(date: .long, time: .omitted))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            // 1. Heatmap (Weekly)
            VStack(alignment: .leading) {
                Text("analytics_heatmap_title_weekly")
                    .font(.headline)
                HeatmapView(tasks: tasks, days: 7)
                    .frame(height: 150)
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(12)
            
            // 2. Velocity
            VStack(alignment: .leading) {
                Text("analytics_velocity_title")
                    .font(.headline)
                VelocityChartView(tasks: tasks)
                    .frame(height: 250)
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(12)
            
            Spacer()
        }
        .padding()
        .frame(width: 595, height: 842) // Enforce A4 size
        .background(Color.white)
    }
}

#if os(iOS)
struct ShareSheet: UIViewControllerRepresentable {
    var activityItems: [Any]
    var applicationActivities: [UIActivity]? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: activityItems, applicationActivities: applicationActivities)
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
#endif

struct HeatmapView: View {
    let tasks: [TaskItem]
    var days: Int = 365
    @Environment(\.locale) var locale
    
    var calendar: Calendar {
        var cal = Calendar.current
        cal.locale = locale
        return cal
    }
    
    // Prepare data: Array of (Date, Count of Crucial Tasks)
    var data: [(date: Date, count: Int)] {
        let today = calendar.startOfDay(for: Date())
        let startDate = calendar.date(byAdding: .day, value: -days, to: today)!
        
        let filteredTasks = tasks.filter { 
            let taskDate = calendar.startOfDay(for: $0.scheduledDate)
            return $0.isCompleted && $0.priority == 1 && taskDate >= startDate
        }
        
        let grouped = Dictionary(grouping: filteredTasks) { task in
            calendar.startOfDay(for: task.scheduledDate)
        }
        
        var result: [(date: Date, count: Int)] = []
        for i in 0..<days {
             if let date = calendar.date(byAdding: .day, value: -i, to: today) {
                 let count = grouped[date]?.count ?? 0
                 result.append((date, count))
             }
        }
        
        return result.sorted { $0.date < $1.date }
    }
    
    var body: some View {
        Chart(data, id: \.date) { item in
            RectangleMark(
                x: .value("Date", item.date, unit: .day),
                y: .value("Day", weekday(for: item.date))
            )
            .foregroundStyle(Color.green.opacity(Double(item.count) * 0.2 + 0.1))
        }
        .chartXAxis {
            AxisMarks(values: .automatic) { value in
                AxisGridLine()
                AxisTick()
                if let date = value.as(Date.self) {
                     AxisValueLabel(format: Date.FormatStyle(date: .numeric, time: .omitted).locale(locale))
                }
            }
        }
    }
    
    func weekday(for date: Date) -> Int {
        calendar.component(.weekday, from: date)
    }
}

struct VelocityChartView: View {
    let tasks: [TaskItem]
    
    var data: [TaskItem] {
        tasks.filter { $0.isCompleted && $0.actualDuration != nil && $0.estimatedDuration != nil }
            .suffix(10) // Last 10 tasks
    }
    
    var body: some View {
        Chart(data) { task in
            BarMark(
                x: .value("analytics_axis_task", task.title),
                y: .value("analytics_axis_duration", task.estimatedDuration ?? 0)
            )
            .foregroundStyle(.blue)
            .position(by: .value("Type", "analytics_legend_estimated"))
            
            BarMark(
                x: .value("analytics_axis_task", task.title),
                y: .value("analytics_axis_duration", task.actualDuration ?? 0)
            )
            .foregroundStyle(.pink)
            .position(by: .value("Type", "analytics_legend_actual"))
        }
    }
}

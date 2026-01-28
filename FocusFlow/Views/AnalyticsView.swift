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
                    Text("Productivité (Cette Semaine)")
                        .font(.headline)
                    HeatmapView(tasks: tasks, days: 7)
                        .frame(height: 100)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(12)
                
                // 2. Velocity
                VStack(alignment: .leading) {
                    Text("Vélocité (Estimé vs Réel)")
                        .font(.headline)
                    VelocityChartView(tasks: tasks)
                        .frame(height: 250)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(12)
                
                // 3. Export PDF
                Button(action: exportPDF) {
                    Label("Exporter le Bilan PDF", systemImage: "doc.text.fill")
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .navigationTitle("Analyses")
        .sheet(isPresented: $showShareSheet) {
            if let url = pdfURL {
                ShareSheet(activityItems: [url])
            }
        }
    }
    
    @State private var pdfURL: URL?
    @State private var showShareSheet = false

    func exportPDF() {
        let renderer = ImageRenderer(content: self.body)
        // Ideally we generate a specific PDF view.
        // For simple MVP: Print logs or basic alert.
        // To do real PDF: UIGraphicsPDFRenderer (UIKit) or ImageRenderer (SwiftUI 4).
        
        let url = URL.documentsDirectory.appending(path: "FocusFlow_Report.pdf")
        
        renderer.render { size, context in
            var box = CGRect(x: 0, y: 0, width: size.width, height: size.height)
            guard let pdf = CGContext(url as CFURL, mediaBox: &box, nil) else { return }
            
            pdf.beginPDFPage(nil)
            context(pdf)
            pdf.endPDFPage()
            pdf.closePDF()
        }
        
        pdfURL = url
        showShareSheet = true
    }
}

// ShareSheet Wrapper
struct ShareSheet: UIViewControllerRepresentable {
    var activityItems: [Any]
    var applicationActivities: [UIActivity]? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: activityItems, applicationActivities: applicationActivities)
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct HeatmapView: View {
    let tasks: [TaskItem]
    var days: Int = 365
    
    // Prepare data: Array of (Date, Count of Crucial Tasks)
    var data: [(date: Date, count: Int)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let startDate = calendar.date(byAdding: .day, value: -days, to: today)!
        
        let filteredTasks = tasks.filter { 
            let taskDate = calendar.startOfDay(for: $0.scheduledDate)
            return $0.isCompleted && $0.priority == 1 && taskDate >= startDate
        }
        
        let grouped = Dictionary(grouping: filteredTasks) { task in
            calendar.startOfDay(for: task.scheduledDate)
        }
        
        // Ensure we show all days even if 0 count?
        // For a week, it's nice to see empty days.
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
                y: .value("Day", weekday(for: item.date)) // Just 1 row or weekday to make a github grid?
                // GitHub grid: X=Week, Y=Weekday.
            )
            .foregroundStyle(Color.green.opacity(Double(item.count) * 0.2 + 0.1))
        }
        // Simplified "Bar Code" style if Grid is hard in Charts without explicit Week calculation
        // Let's try to emulate GitHub Grid:
        // X = Week Number, Y = Weekday
    }
    
    func weekday(for date: Date) -> Int {
        Calendar.current.component(.weekday, from: date)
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
                x: .value("Tâche", task.title),
                y: .value("Durée", task.estimatedDuration ?? 0)
            )
            .foregroundStyle(.blue)
            .position(by: .value("Type", "Estimé"))
            
            BarMark(
                x: .value("Tâche", task.title),
                y: .value("Durée", task.actualDuration ?? 0)
            )
            .foregroundStyle(.pink)
            .position(by: .value("Type", "Réel"))
        }
    }
}


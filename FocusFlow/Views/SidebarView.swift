import SwiftUI
import SwiftData

struct SidebarView: View {
    @Binding var selectedFilter: String?
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Category.name) private var categories: [Category]
    @State private var showingAddCategory = false
    @State private var newCategoryName = ""
    
    @Query private var userProgressRecords: [UserProgress]
    
    private var currentUserProgress: UserProgress? {
        userProgressRecords.first
    }

    var body: some View {
        List(selection: $selectedFilter) {
            // Gamification Header
            Section {
                if let progress = currentUserProgress {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(GamificationManager.shared.getLevel(xp: progress.totalXP))
                            .font(.headline)
                            .foregroundStyle(.primary)
                        
                        HStack {
                            Text("gamification_xp \(progress.totalXP)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            if progress.currentStreak > 0 {
                                Text("🔥 \(progress.currentStreak) unit_days")
                                    .font(.caption)
                                    .bold()
                                    .foregroundStyle(.orange)
                            }
                        }
                        
                        // Simple Progress Bar
                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                Rectangle()
                                    .frame(width: geometry.size.width, height: 6)
                                    .opacity(0.3)
                                    .foregroundColor(.gray)
                                
                                Rectangle()
                                    .frame(width: min(CGFloat(GamificationManager.shared.getLevelProgress(xp: progress.totalXP)) * geometry.size.width, geometry.size.width), height: 6)
                                    .foregroundColor(.accentColor)
                            }
                            .cornerRadius(3)
                        }
                        .frame(height: 6)
                    }
                    .padding(.vertical, 4)
                } else {
                    Text("gamification_loading")
                        .font(.caption)
                        .onAppear {
                            if userProgressRecords.isEmpty {
                                modelContext.insert(UserProgress())
                            }
                        }
                }
            }
            
            Section("Filters") {
                NavigationLink(value: "Today") {
                    Label("sidebar_filter_today", systemImage: "sun.max")
                }
                NavigationLink(value: "Scheduled") {
                    Label("sidebar_filter_scheduled", systemImage: "calendar.badge.clock")
                }
                NavigationLink(value: "Review") {
                    Label("sidebar_filter_review", systemImage: "checklist.checked")
                }
                NavigationLink(value: "Crucial") {
                    Label("sidebar_filter_crucial", systemImage: "exclamationmark.3")
                }
                NavigationLink(value: "All") {
                    Label("sidebar_filter_all", systemImage: "tray.full")
                }
                NavigationLink(value: "Prayers") {
                    Label("sidebar_filter_prayers", systemImage: "moon.stars.fill")
                }
                NavigationLink(value: "Analytics") {
                    Label("sidebar_filter_analytics", systemImage: "chart.bar.xaxis")
                }
            }
            
            Section("sidebar_section_categories") {
                ForEach(categories) { category in
                    NavigationLink(value: category.name) {
                        Label(category.name, systemImage: "folder")
                            .foregroundColor(Color(hex: category.hexColor))
                    }
                }
            }
            
            Section {
                 NavigationLink(value: "Settings") { // We will need to handle this value in ContentView navigation destination or just use a button
                    Label("sidebar_settings_manage", systemImage: "gear")
                }
            }
        }
        .navigationTitle("FocusFlow")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { showingAddCategory = true }) {
                    Label("Add Category", systemImage: "folder.badge.plus")
                }
            }
        }
        .sheet(isPresented: $showingAddCategory) {
            NavigationStack {
                Form {
                    TextField("Nom de la catégorie", text: $newCategoryName)
                }
                .navigationTitle("Nouvelle Catégorie")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Annuler") { showingAddCategory = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Ajouter") {
                            let newCategory = Category(name: newCategoryName)
                            modelContext.insert(newCategory)
                            showingAddCategory = false
                            newCategoryName = ""
                        }
                        .disabled(newCategoryName.isEmpty)
                    }
                }
            }
            .frame(minWidth: 300, minHeight: 200)
        }
    }
}

// Helper for Color from Hex
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

import SwiftUI
import SwiftData
import CoreLocation
import Combine

struct PrayerScheduleView: View {
    @State private var locationManager = LocationManager()
    @State private var prayers: [Prayer] = []
    @State private var errorMessage: String?
    @State private var isLoading = false
    
    @Environment(\.modelContext) private var modelContext
    @Query private var prayerRecords: [PrayerRecord]
    
    // Notifications enabled state (simplified persistence via AppStorage for each prayer generic name)
    @AppStorage("notify_Fajr") private var notifyFajr = false
    @AppStorage("notify_Dhuhr") private var notifyDhuhr = false
    @AppStorage("notify_Asr") private var notifyAsr = false
    @AppStorage("notify_Maghrib") private var notifyMaghrib = false
    @AppStorage("notify_Isha") private var notifyIsha = false
    
    var body: some View {
        VStack {
            if isLoading {
                ProgressView("prayer_loading")
            } else if let error = errorMessage {
                ContentUnavailableView {
                    Label("generic_error", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(error)
                    Button("generic_retry") {
                        locationManager.requestLocation()
                    }
                }
            } else {
                List {
                    // Next Prayer Section
                    if let nextPrayer = getNextPrayer() {
                        Section {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("prayer_next_title")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                HStack {
                                    Text(nextPrayer.name)
                                        .font(.largeTitle)
                                        .bold()
                                    Spacer()
                                    CountdownView(targetDate: nextPrayer.time)
                                }
                            }
                        }
                    }
                    
                    Section("prayer_today_section") {
                        ForEach(prayers) { prayer in
                            PrayerRow(prayer: prayer, isCompleted: isCompleted(prayer), notifyBinding: binding(for: prayer)) {
                                toggleCompletion(prayer)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("sidebar_filter_prayers")
        .onAppear {
            locationManager.requestLocation()
        }
        .onChange(of: locationManager.location) { _, newLocation in
            if let location = newLocation {
                 fetchPrayers(coordinate: location.coordinate)
            }
        }
        .onChange(of: locationManager.authorizationStatus) { _, status in
            if status == .denied {
                errorMessage = String(localized: "prayer_error_location")
            }
        }
    }
    
    // Binding helper
    private func binding(for prayer: Prayer) -> Binding<Bool> {
        switch prayer.name {
        case "Fajr": return $notifyFajr
        case "Dhuhr": return $notifyDhuhr
        case "Asr": return $notifyAsr
        case "Maghrib": return $notifyMaghrib
        case "Isha": return $notifyIsha
        default: return .constant(false)
        }
    }
    
    private func fetchPrayers(coordinate: CLLocationCoordinate2D) {
        isLoading = true
        PrayerService.shared.fetchPrayerTimes(coordinate: coordinate) { result in
            DispatchQueue.main.async {
                isLoading = false
                switch result {
                case .success(let fetchedPrayers):
                    self.prayers = fetchedPrayers
                    // Schedule notifications if enabled (refresh schedule)
                    rescheduleNotifications()
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }
    
    private func getNextPrayer() -> Prayer? {
        let now = Date()
        return prayers.first { $0.time > now }
    }
    
    private func isCompleted(_ prayer: Prayer) -> Bool {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        return prayerRecords.contains { $0.date == startOfDay && $0.prayerName == prayer.name && $0.isCompleted }
    }
    
    private func toggleCompletion(_ prayer: Prayer) {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        if let existing = prayerRecords.first(where: { $0.date == startOfDay && $0.prayerName == prayer.name }) {
            // Toggle
            existing.isCompleted.toggle()
            // If now incomplete? keep record or delete? Let's just keep with false or delete.
            // Simplified: update value.
        } else {
            let record = PrayerRecord(date: Date(), prayerName: prayer.name, isCompleted: true)
            modelContext.insert(record)
        }
        try? modelContext.save()
    }
    
    private func rescheduleNotifications() {
        // Simple logic: for each prayer in list, if enabled, schedule.
        // Important: check if prayer time is in future.
        let now = Date()
        for prayer in prayers {
            let enabled = binding(for: prayer).wrappedValue
            if enabled && prayer.time > now {
                NotificationManager.shared.schedulePrayerNotification(prayerName: prayer.name, date: prayer.time, playSound: true)
            } else {
                // If disabled or passed, cancel (though cancel requires date object, which implies we only cancel this specific instance)
                // If passed, notification won't fire anyway.
                // If disabled, we should clean up.
                 NotificationManager.shared.cancelPrayerNotification(prayerName: prayer.name, date: prayer.time)
            }
        }
    }
}

struct PrayerRow: View {
    let prayer: Prayer
    let isCompleted: Bool
    @Binding var notifyBinding: Bool
    let toggleAction: () -> Void
    
    var body: some View {
        HStack {
            Button(action: toggleAction) {
                Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isCompleted ? .green : .secondary)
            }
            .buttonStyle(.plain)
            
            Text(prayer.name)
                .font(.headline)
            Spacer()
            Text(prayer.formattedTime)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Button(action: {
                notifyBinding.toggle()
                // Trigger reschedule manually or rely on view refresh? View refresh won't trigger rescheduleNotifications automatically unless we watch the binding.
                // Better: The parent handles rescheduling in .onChange of these bindings? 
                // Integrating logic here for simplicity:
                if notifyBinding {
                    NotificationManager.shared.schedulePrayerNotification(prayerName: prayer.name, date: prayer.time, playSound: true)
                } else {
                    NotificationManager.shared.cancelPrayerNotification(prayerName: prayer.name, date: prayer.time)
                }
            }) {
                Image(systemName: notifyBinding ? "bell.fill" : "bell.slash")
                    .foregroundStyle(notifyBinding ? .yellow : .gray)
            }
            .buttonStyle(.plain)
        }
    }
}

struct CountdownView: View {
    let targetDate: Date
    @State private var timeString: String = ""
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var body: some View {
        Text(timeString)
            .font(.title2)
            .monospacedDigit()
            .onReceive(timer) { _ in
                updateTime()
            }
            .onAppear {
                updateTime()
            }
    }
    
    private func updateTime() {
        let diff = targetDate.timeIntervalSinceNow
        if diff > 0 {
            let hours = Int(diff) / 3600
            let minutes = (Int(diff) % 3600) / 60
            let seconds = Int(diff) % 60
            timeString = String(format: "-%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            timeString = String(localized: "prayer_now")
        }
    }
}


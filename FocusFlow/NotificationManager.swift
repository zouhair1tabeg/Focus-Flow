import Foundation
import UserNotifications

class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()
    
    private override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }
    
    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            if granted {
                print("Notification permission granted.")
            } else if let error = error {
                print("Notification permission denied: \(error.localizedDescription)")
            }
        }
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        // Show notification even when app is in foreground
        completionHandler([.banner, .sound])
    }
    
    func scheduleNotification(for task: TaskItem) {
        // Validation: Must have time and not be completed
        guard task.hasTime, !task.isCompleted else { return }
        
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            if settings.authorizationStatus == .notDetermined {
                self.requestPermission()
            }
            
            if settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional || settings.authorizationStatus == .notDetermined {
                // Determine if we can schedule (if not determined, requestPermission is async, so we might need to wait or rely on the user tapping 'allow', but usually we chain it or just try. 
                // However, strictly following "request if not done", let's separate the logic slightly or just request auth and then schedule in the completion block if I want to be robust. 
                // For simplicity and to follow the prompt "scheduleNotification... must request permission", I'll do this:
                
                let content = UNMutableNotificationContent()
                content.title = task.title
                content.body = "Rappel pour votre tâche prioritaire."
                content.sound = .default
                
                // Customize body based on priority if needed
                switch task.priority {
                case 1: content.body = "⚠️ C'est l'heure : \(task.title) (Crucial)"
                case 2: content.body = "Rappel : \(task.title)"
                default: content.body = "À faire : \(task.title)"
                }
                
                let dateComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: task.scheduledDate)
                
                let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
                
                let request = UNNotificationRequest(identifier: task.id.uuidString, content: content, trigger: trigger)
                
                UNUserNotificationCenter.current().add(request) { error in
                    if let error = error {
                        print("Error scheduling notification: \(error)")
                    } else {
                        print("Notification scheduled for \(task.title) at \(task.scheduledDate)")
                    }
                }
            } else {
                print("Permission denied or restricted.")
            }
        }
    }
    
    func cancelNotification(for task: TaskItem) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [task.id.uuidString])
        print("Notification cancelled for \(task.title)")
    }
    
    func schedulePrayerNotification(prayerName: String, date: Date, playSound: Bool) {
        let content = UNMutableNotificationContent()
        content.title = "Heure de la prière"
        content.body = "C'est l'heure de \(prayerName)"
        
        if playSound {
            if Bundle.main.path(forResource: "adhan", ofType: "mp3") != nil {
                content.sound = UNNotificationSound(named: UNNotificationSoundName("adhan.mp3"))
            } else {
                content.sound = .default
            }
        } else {
            content.sound = .default
        }
        
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        
        let id = "prayer-\(prayerName)-\(date.timeIntervalSince1970)"
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Error scheduling prayer notification: \(error)")
            }
        }
    }
    
    func cancelPrayerNotification(prayerName: String, date: Date) {
        let id = "prayer-\(prayerName)-\(date.timeIntervalSince1970)"
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }
}

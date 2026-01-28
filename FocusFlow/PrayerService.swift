import Foundation
import CoreLocation

struct PrayerTimesResponse: Codable {
    let data: PrayerData
}

struct PrayerData: Codable {
    let timings: [String: String]
    let date: DateInfo
}

struct DateInfo: Codable {
    let readable: String
    let timestamp: String
}

struct Prayer: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let time: Date
    
    // For locking/checking completion
    var formattedTime: String {
        return time.formatted(date: .omitted, time: .shortened)
    }
}

class PrayerService {
    static let shared = PrayerService()
    
    private init() {}
    
    func fetchPrayerTimes(coordinate: CLLocationCoordinate2D, method: Int = 2, completion: @escaping (Result<[Prayer], Error>) -> Void) {
        // API: http://api.aladhan.com/v1/timings/<timestamp>?latitude=...&longitude=...&method=...
        // Using current date
        let date = Date()
        let timestamp = Int(date.timeIntervalSince1970)
        
        let urlString = "https://api.aladhan.com/v1/timings/\(timestamp)?latitude=\(coordinate.latitude)&longitude=\(coordinate.longitude)&method=\(method)"
        
        guard let url = URL(string: urlString) else {
            completion(.failure(NSError(domain: "Invalid URL", code: 0)))
            return
        }
        
        URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(NSError(domain: "No Data", code: 0)))
                return
            }
            
            do {
                let decoder = JSONDecoder()
                let result = try decoder.decode(PrayerTimesResponse.self, from: data)
                let timings = result.data.timings
                
                // Converting string "HH:mm" to Date
                // The API returns distinct prayer names
                let prayerNames = ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]
                var prayers: [Prayer] = []
                
                let dateFormatter = DateFormatter()
                dateFormatter.dateFormat = "HH:mm"
                dateFormatter.timeZone = TimeZone.current // Assuming API returns local time (wait, API returns generic time string, need to combine with today's date)
                
                // Actually the API returns time strings like "05:30". We need to compose it with today's day components.
                let calendar = Calendar.current
                
                for name in prayerNames {
                    if let timeString = timings[name] {
                        // timeString might be "05:30 (WIB)" sometimes, but usually just "05:30"
                        // Safer parsing: take first 5 chars
                        let cleanedTime = String(timeString.prefix(5))
                        
                        if let datePart = dateFormatter.date(from: cleanedTime) {
                            // Combine with today
                            var components = calendar.dateComponents([.year, .month, .day], from: Date())
                            let timeComponents = calendar.dateComponents([.hour, .minute], from: datePart)
                            
                            components.hour = timeComponents.hour
                            components.minute = timeComponents.minute
                            
                            if let finalDate = calendar.date(from: components) {
                                prayers.append(Prayer(name: name, time: finalDate))
                            }
                        }
                    }
                }
                
                // Sort by time
                prayers.sort { $0.time < $1.time }
                
                completion(.success(prayers))
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }
}

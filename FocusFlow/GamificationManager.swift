import Foundation
import SwiftData

class GamificationManager {
    static let shared = GamificationManager()
    
    private init() {}
    
    /// Calculate level based on total XP
    func getLevel(xp: Int) -> String {
        switch xp {
        case 0..<1000: return "Junior Dev"
        case 1000..<5000: return "Intermediate Dev"
        case 5000..<10000: return "Senior Dev"
        case 10000..<50000: return "Tech Lead"
        default: return "CTO"
        }
    }
    
    /// Progress to next level (0.0 to 1.0)
    func getLevelProgress(xp: Int) -> Double {
        let (min, max) = getLevelRange(xp: xp)
        if max == Int.max { return 1.0 }
        return Double(xp - min) / Double(max - min)
    }
    
    private func getLevelRange(xp: Int) -> (min: Int, max: Int) {
        switch xp {
        case 0..<1000: return (0, 1000)
        case 1000..<5000: return (1000, 5000)
        case 5000..<10000: return (5000, 10000)
        case 10000..<50000: return (10000, 50000)
        default: return (50000, Int.max)
        }
    }
    
    /// Award XP for task completion
    func completeTask(task: TaskItem, userProgress: UserProgress) {
        // XP Calculation
        let baseXP = 10
        let priorityBonus = (task.priority == 1) ? 40 : 0 // +40 for Crucial (Total 50)
        let earnedXP = baseXP + priorityBonus
        
        userProgress.totalXP += earnedXP
        
        // Streak Logic
        updateStreak(userProgress: userProgress, priority: task.priority)
    }
    
    private func updateStreak(userProgress: UserProgress, priority: Int) {
        // Only Crucial tasks count for the "Crucial Streak" mentioned in prompt? 
        // Prompt says: "Streaks (Séries) : Calcule le nombre de jours consécutifs où au moins une tâche "Cruciale" a été terminée."
        guard priority == 1 else { return }
        
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        if let lastDate = userProgress.lastTaskCompletionDate {
            let lastDay = calendar.startOfDay(for: lastDate)
            
            if calendar.isDate(lastDay, inSameDayAs: today) {
                // Already extended streak today, do nothing
            } else if let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
                      calendar.isDate(lastDay, inSameDayAs: yesterday) {
                // Continued streak
                userProgress.currentStreak += 1
            } else {
                // Broken streak
                userProgress.currentStreak = 1
            }
        } else {
            // First ever
            userProgress.currentStreak = 1
        }
        
        // Update max
        if userProgress.currentStreak > userProgress.longestStreak {
            userProgress.longestStreak = userProgress.currentStreak
        }
        
        // Update date
        userProgress.lastTaskCompletionDate = Date()
    }
}

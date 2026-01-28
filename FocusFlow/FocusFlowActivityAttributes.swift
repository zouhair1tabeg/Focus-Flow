import Foundation

#if canImport(ActivityKit)
import ActivityKit
#endif

/// Attributes for the FocusFlow Live Activity.
public struct FocusFlowActivityAttributes {
    /// Fixed, non-changing properties about the activity
    public var taskID: UUID

    public init(taskID: UUID) {
        self.taskID = taskID
    }
}

#if canImport(ActivityKit) && (os(iOS) || os(watchOS) || os(visionOS))
@available(iOS 16.1, watchOS 10.0, visionOS 1.0, *)
extension FocusFlowActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        /// Dynamic state that changes over time
        public var taskTitle: String
        public var endDate: Date? // For timer
        public var isCompleted: Bool

        public init(taskTitle: String, endDate: Date?, isCompleted: Bool) {
            self.taskTitle = taskTitle
            self.endDate = endDate
            self.isCompleted = isCompleted
        }
    }
}
#endif


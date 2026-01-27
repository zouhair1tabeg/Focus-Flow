//
//  Item.swift
//  FocusFlow
//
//  Created by zouhair on 27/1/2026.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}

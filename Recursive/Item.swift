//
//  Item.swift
//  Recursive
//
//  Created by Zhenzhuo Ye on 8/12/2026.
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

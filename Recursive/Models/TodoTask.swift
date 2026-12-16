//
//  TodoTask.swift
//  Recursive
//
//  Created by Zhenzhuo Ye on 8/12/2026.
//


import Foundation
import SwiftData

@Model
final class TodoTask {
    @Attribute(.unique) var id: UUID
    var content: String
    var isCompleted: Bool
    var createdAt: Date
    var completedAt: Date?

    init(content: String) {
        self.id = UUID()
        self.content = content
        self.isCompleted = false
        self.createdAt = Date()
        self.completedAt = nil
    }
}

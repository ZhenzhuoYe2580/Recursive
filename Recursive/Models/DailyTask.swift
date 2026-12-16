//
//  DailyTask.swift
//  Recursive
//
//  Created by Zhenzhuo Ye on 8/12/2026.
//


import Foundation
import SwiftData

@Model
final class DailyTask {
    @Attribute(.unique) var id: UUID
    var planTaskId: UUID
    var date: Date
    var category: String
    var content: String
    var isCompleted: Bool
    var completedAt: Date?
    var sortOrder: Int

    init(planTask: PlanTask, date: Date) {
        self.id = UUID()
        self.planTaskId = planTask.id
        self.date = Calendar.current.startOfDay(for: date)
        self.category = planTask.category
        self.content = planTask.content
        self.isCompleted = false
        self.completedAt = nil
        self.sortOrder = planTask.sortOrder
    }
}

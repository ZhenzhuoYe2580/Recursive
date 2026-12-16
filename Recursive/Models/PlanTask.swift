//
//  PlanTask.swift
//  Recursive
//
//  Created by Zhenzhuo Ye on 8/12/2026.
//


import Foundation
import SwiftData

// 为什么task category没有使用下述的标记，plantask是作为可以直接调用的object所以才加入notation吗
// weekday的规则 1对于monday 7对应sunday

@Model
final class PlanTask {
    @Attribute(.unique) var id: UUID
    var weekday: Int
    var category: String
    var content: String
    var sortOrder: Int

    init(
        weekday: Int,
        category: TaskCategory,
        content: String,
        sortOrder: Int = 0
    ) {
        self.id = UUID()
        self.weekday = weekday
        self.category = category.rawValue
        self.content = content
        self.sortOrder = sortOrder
    }
}

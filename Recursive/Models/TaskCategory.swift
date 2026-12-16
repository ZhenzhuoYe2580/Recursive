//
//  TaskCategory.swift
//  Recursive
//
//  Created by Zhenzhuo Ye on 8/12/2026.
//


import SwiftUI

enum TaskCategory: String, Codable, CaseIterable {
    case study = "Study"
    case career = "Career"
    case fitness = "Fitness"

    var color: Color {
        switch self {
        case .study:
            return .blue
        case .career:
            return .orange
        case .fitness:
            return .green
        }
    }
}

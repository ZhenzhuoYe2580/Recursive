//
//  AppState.swift
//  Recursive
//
//  Created by Zhenzhuo Ye on 8/12/2026.
//


import Foundation
import SwiftData

@Model
final class AppState {
    @Attribute(.unique) var id: String
    var lastGeneratedDate: Date?

    init() {
        self.id = "appState"
        self.lastGeneratedDate = nil
    }
}

//
//  RecursiveApp.swift
//  Recursive
//
//  Created by Zhenzhuo Ye on 8/12/2026.
//


import SwiftUI
import SwiftData

@main
struct RecursiveApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(
            for: [
                PlanTask.self,
                DailyTask.self,
                TodoTask.self,
                AppState.self
            ]
        )
    }
}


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
            ],
            inMemory: useInMemoryStore
        )
    }

    private var useInMemoryStore: Bool {
        #if DEBUG && targetEnvironment(simulator)
        ProcessInfo.processInfo.arguments.contains("-inMemoryUITests")
        #else
        false
        #endif
    }
}


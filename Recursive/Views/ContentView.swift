//
//  ContentView.swift
//  Recursive
//
//  Created by Zhenzhuo Ye on 8/12/2026.
//


import SwiftUI
import SwiftData
import UIKit

struct ContentView: View {

    @Environment(\.modelContext)
    private var modelContext

    @Environment(\.scenePhase)
    private var scenePhase

    @State private var reviewDate = Date()
    @State private var refreshError: String?

    var body: some View {
        TabView {
            Tab("Today", systemImage: "sun.max") {
                TodayView()
            }

            Tab("Plan", systemImage: "calendar") {
                PlanView()
            }

            Tab("Review", systemImage: "chart.pie") {
                ReviewView(today: reviewDate)
            }
        }
        .onChange(
            of: scenePhase,
            initial: true
        ) { _, newPhase in
            if newPhase == .active {
                refreshDailyTasks()
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: .NSCalendarDayChanged
            )
        ) { _ in
            if scenePhase == .active {
                refreshDailyTasks()
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: UIApplication.significantTimeChangeNotification
            )
        ) { _ in
            if scenePhase == .active {
                refreshDailyTasks()
            }
        }
        .alert(
            "Unable to refresh tasks",
            isPresented: Binding(
                get: { refreshError != nil },
                set: {
                    if !$0 {
                        refreshError = nil
                    }
                }
            )
        ) {
            Button("Retry") {
                refreshDailyTasks()
            }

            Button("OK", role: .cancel) {}
        } message: {
            Text(refreshError ?? "")
        }
    }

    private func refreshDailyTasks() {
        reviewDate = Date()
        do {
            let service = DailyTaskService(
                modelContext: modelContext
            )

            try service.refresh()
            refreshError = nil

        } catch {
            refreshError = error.localizedDescription
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(
            for: [
                PlanTask.self,
                DailyTask.self,
                TodoTask.self,
                AppState.self
            ],
            inMemory: true
        )
}

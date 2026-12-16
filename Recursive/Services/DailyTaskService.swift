//
//  DailyTaskService.swift
//  Recursive
//
//  Created by Zhenzhuo Ye on 8/12/2026.
//


import Foundation
import SwiftData

@MainActor
final class DailyTaskService {

    private let modelContext: ModelContext
    private let calendar = Calendar.current

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Public Entry Point

    func refresh(now: Date = Date()) throws {
        do {
            try generateMissingTasks(now: now)
            try syncTodayTasks(now: now)
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    // MARK: - Generate Missing Tasks

    private func generateMissingTasks(
        now: Date
    ) throws {
        let today = calendar.startOfDay(for: now)
        let state = try getAppState()

        let startDate: Date

        if let lastDate = state.lastGeneratedDate {
            let lastDay = calendar.startOfDay(for: lastDate)

            guard lastDay < today else {
                return
            }

            guard let nextDay = calendar.date(
                byAdding: .day,
                value: 1,
                to: lastDay
            ) else {
                return
            }

            startDate = nextDay
        } else {
            startDate = today
        }

        let planTasks = try modelContext.fetch(
            FetchDescriptor<PlanTask>()
        )

        var currentDate = startDate

        while currentDate <= today {

            let weekday = weekdayNumber(
                for: currentDate
            )

            let matchingPlans = planTasks.filter {
                $0.weekday == weekday
            }

            let existingTasks = try fetchDailyTasks(
                for: currentDate
            )

            let existingPlanIDs = Set(
                existingTasks.map(\.planTaskId)
            )

            for plan in matchingPlans {
                guard !existingPlanIDs.contains(plan.id)
                else {
                    continue
                }

                let dailyTask = DailyTask(
                    planTask: plan,
                    date: currentDate
                )

                modelContext.insert(dailyTask)
            }

            state.lastGeneratedDate = currentDate

            guard let nextDay = calendar.date(
                byAdding: .day,
                value: 1,
                to: currentDate
            ) else {
                break
            }

            currentDate = nextDay
        }
    }

    // MARK: - Sync Today's Tasks

    private func syncTodayTasks(
        now: Date
    ) throws {
        let today = calendar.startOfDay(for: now)
        let weekday = weekdayNumber(for: today)

        let plans = try modelContext.fetch(
            FetchDescriptor<PlanTask>()
        ).filter {
            $0.weekday == weekday
        }

        let dailyTasks = try fetchDailyTasks(
            for: today
        )

        let plansByID = Dictionary(
            uniqueKeysWithValues: plans.map {
                ($0.id, $0)
            }
        )

        let existingPlanIDs = Set(
            dailyTasks.map(\.planTaskId)
        )

        // Update or remove incomplete tasks

        for task in dailyTasks {

            guard !task.isCompleted else {
                continue
            }

            if let plan = plansByID[task.planTaskId] {
                task.content = plan.content
                task.category = plan.category
                task.sortOrder = plan.sortOrder
            } else {
                modelContext.delete(task)
            }
        }

        // Insert newly added plan tasks

        for plan in plans {
            guard !existingPlanIDs.contains(plan.id)
            else {
                continue
            }

            modelContext.insert(
                DailyTask(
                    planTask: plan,
                    date: today
                )
            )
        }
    }

    // MARK: - Fetch Daily Tasks

    private func fetchDailyTasks(
        for date: Date
    ) throws -> [DailyTask] {

        let start = calendar.startOfDay(for: date)

        guard let end = calendar.date(
            byAdding: .day,
            value: 1,
            to: start
        ) else {
            return []
        }

        let descriptor = FetchDescriptor<DailyTask>(
            predicate: #Predicate<DailyTask> { task in
                task.date >= start &&
                task.date < end
            }
        )

        return try modelContext.fetch(descriptor)
    }

    // MARK: - App State

    private func getAppState() throws -> AppState {

        let descriptor = FetchDescriptor<AppState>()

        if let state = try modelContext
            .fetch(descriptor).first {
            return state
        }

        let state = AppState()
        modelContext.insert(state)

        return state
    }

    // MARK: - Weekday Conversion

    private func weekdayNumber(
        for date: Date
    ) -> Int {
        let weekday = calendar.component(
            .weekday,
            from: date
        )

        return ((weekday + 5) % 7) + 1
    }
}

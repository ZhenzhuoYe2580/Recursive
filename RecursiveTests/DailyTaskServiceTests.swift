//
//  DailyTaskServiceTests.swift
//  RecursiveTests
//
//  Created by Zhenzhuo Ye on 8/12/2026.
//


import Foundation
import SwiftData
import Testing

@testable import Recursive

@Suite("DailyTaskService Tests")
@MainActor
struct DailyTaskServiceTests {

    // MARK: - Test Helpers

    private func makeContainer() throws -> ModelContainer {
        let schema = Schema([
            PlanTask.self,
            DailyTask.self,
            TodoTask.self,
            AppState.self
        ])

        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: true
        )

        return try ModelContainer(
            for: schema,
            configurations: [configuration]
        )
    }

    private func date(
        _ year: Int,
        _ month: Int,
        _ day: Int
    ) -> Date {
        Calendar.current.date(
            from: DateComponents(
                year: year,
                month: month,
                day: day,
                hour: 12
            )
        )!
    }

    private func insertPlan(
        into context: ModelContext,
        weekday: Int = 1,
        content: String = "Push-ups 20"
    ) throws -> PlanTask {
        let plan = PlanTask(
            weekday: weekday,
            category: .fitness,
            content: content
        )

        context.insert(plan)
        try context.save()

        return plan
    }

    private func fetchTasks(
        from context: ModelContext
    ) throws -> [DailyTask] {
        try context.fetch(
            FetchDescriptor<DailyTask>()
        )
    }

    // MARK: - 1. First Launch

    @Test("First launch generates today's tasks")
    func firstLaunch() throws {
        let container = try makeContainer()
        let context = container.mainContext

        _ = try insertPlan(into: context)

        let service = DailyTaskService(
            modelContext: context
        )

        try service.refresh(
            now: date(2026, 12, 7)
        )

        let tasks = try fetchTasks(from: context)

        #expect(tasks.count == 1)
        #expect(tasks.first?.content == "Push-ups 20")
        #expect(tasks.first?.isCompleted == false)
    }

    // MARK: - 2. No Duplicates

    @Test("Repeated refresh does not duplicate tasks")
    func repeatedRefresh() throws {
        let container = try makeContainer()
        let context = container.mainContext

        _ = try insertPlan(into: context)

        let service = DailyTaskService(
            modelContext: context
        )

        let monday = date(2026, 12, 7)

        for _ in 0..<10 {
            try service.refresh(now: monday)
        }

        let tasks = try fetchTasks(from: context)

        #expect(tasks.count == 1)
    }

    // MARK: - 3. Next Day

    @Test("Next day generates independent tasks")
    func nextDay() throws {
        let container = try makeContainer()
        let context = container.mainContext

        _ = try insertPlan(into: context)

        _ = try insertPlan(
            into: context,
            weekday: 2,
            content: "Squats 20"
        )

        let service = DailyTaskService(
            modelContext: context
        )

        try service.refresh(
            now: date(2026, 12, 7)
        )

        try service.refresh(
            now: date(2026, 12, 8)
        )

        let tasks = try fetchTasks(from: context)

        #expect(tasks.count == 2)
        #expect(tasks.contains {
            $0.content == "Squats 20" &&
            !$0.isCompleted
        })
    }

    // MARK: - 4. Missing Days

    @Test("Missing days are backfilled")
    func missingDays() throws {
        let container = try makeContainer()
        let context = container.mainContext

        for weekday in 1...7 {
            _ = try insertPlan(
                into: context,
                weekday: weekday
            )
        }

        let service = DailyTaskService(
            modelContext: context
        )

        try service.refresh(
            now: date(2026, 12, 7)
        )

        try service.refresh(
            now: date(2026, 12, 13)
        )

        let tasks = try fetchTasks(from: context)

        #expect(tasks.count == 7)
        #expect(tasks.allSatisfy {
            !$0.isCompleted
        })
    }

    // MARK: - 5. Weekly Recurrence

    @Test("Weekly plans repeat automatically")
    func weeklyRecurrence() throws {
        let container = try makeContainer()
        let context = container.mainContext

        _ = try insertPlan(into: context)

        let service = DailyTaskService(
            modelContext: context
        )

        try service.refresh(
            now: date(2026, 12, 7)
        )

        let firstTask = try #require(
            fetchTasks(from: context).first
        )

        firstTask.isCompleted = true
        firstTask.completedAt = date(2026, 12, 7)

        try context.save()

        try service.refresh(
            now: date(2026, 12, 14)
        )

        let tasks = try fetchTasks(from: context)

        #expect(tasks.count == 2)

        #expect(tasks.filter {
            $0.isCompleted
        }.count == 1)

        #expect(tasks.filter {
            !$0.isCompleted
        }.count == 1)
    }

    // MARK: - 6. Update Incomplete Task

    @Test("Incomplete task follows plan changes")
    func updateIncompleteTask() throws {
        let container = try makeContainer()
        let context = container.mainContext

        let plan = try insertPlan(into: context)

        let service = DailyTaskService(
            modelContext: context
        )

        let monday = date(2026, 12, 7)

        try service.refresh(now: monday)

        plan.content = "Push-ups 30"

        try service.refresh(now: monday)

        let tasks = try fetchTasks(from: context)

        #expect(tasks.count == 1)
        #expect(tasks.first?.content == "Push-ups 30")
    }

    // MARK: - 7. Protect Completed Task

    @Test("Completed task preserves original content")
    func protectCompletedTask() throws {
        let container = try makeContainer()
        let context = container.mainContext

        let plan = try insertPlan(into: context)

        let service = DailyTaskService(
            modelContext: context
        )

        let monday = date(2026, 12, 7)

        try service.refresh(now: monday)

        let task = try #require(
            fetchTasks(from: context).first
        )

        task.isCompleted = true
        task.completedAt = monday

        try context.save()

        plan.content = "Push-ups 50"

        try service.refresh(now: monday)

        #expect(task.content == "Push-ups 20")
        #expect(task.isCompleted)
    }

    // MARK: - 8. Delete Incomplete Task

    @Test("Deleting plan removes incomplete daily task")
    func deleteIncompleteTask() throws {
        let container = try makeContainer()
        let context = container.mainContext

        let plan = try insertPlan(into: context)

        let service = DailyTaskService(
            modelContext: context
        )

        let monday = date(2026, 12, 7)

        try service.refresh(now: monday)

        context.delete(plan)

        try service.refresh(now: monday)

        let tasks = try fetchTasks(from: context)

        #expect(tasks.isEmpty)
    }

    // MARK: - 9. Delete Completed Task

    @Test("Deleting plan preserves completed daily task")
    func deleteCompletedTask() throws {
        let container = try makeContainer()
        let context = container.mainContext

        let plan = try insertPlan(into: context)

        let service = DailyTaskService(
            modelContext: context
        )

        let monday = date(2026, 12, 7)

        try service.refresh(now: monday)

        let task = try #require(
            fetchTasks(from: context).first
        )

        task.isCompleted = true
        task.completedAt = monday

        try context.save()

        context.delete(plan)

        try service.refresh(now: monday)

        let tasks = try fetchTasks(from: context)

        #expect(tasks.count == 1)
        #expect(tasks.first?.isCompleted == true)
    }

    // MARK: - 10. Protect Historical Records

    @Test("Plan changes do not modify historical records")
    func protectHistory() throws {
        let container = try makeContainer()
        let context = container.mainContext

        let plan = try insertPlan(into: context)

        let service = DailyTaskService(
            modelContext: context
        )

        try service.refresh(
            now: date(2026, 12, 7)
        )

        try service.refresh(
            now: date(2026, 12, 14)
        )

        plan.content = "Push-ups 50"

        try service.refresh(
            now: date(2026, 12, 14)
        )

        let tasks = try fetchTasks(from: context)

        let historicalTask = try #require(
            tasks.first {
                Calendar.current.isDate(
                    $0.date,
                    inSameDayAs: date(2026, 12, 7)
                )
            }
        )

        #expect(historicalTask.content == "Push-ups 20")
        #expect(!historicalTask.isCompleted)

        let currentTask = try #require(
            tasks.first {
                Calendar.current.isDate(
                    $0.date,
                    inSameDayAs: date(2026, 12, 14)
                )
            }
        )

        #expect(currentTask.content == "Push-ups 50")
    }

    // MARK: - 11. Empty Plan

    @Test("Empty days still update generation state")
    func emptyPlan() throws {
        let container = try makeContainer()
        let context = container.mainContext

        let service = DailyTaskService(
            modelContext: context
        )

        let monday = date(2026, 12, 7)

        try service.refresh(now: monday)

        let tasks = try fetchTasks(from: context)

        let states = try context.fetch(
            FetchDescriptor<AppState>()
        )

        let state = try #require(states.first)

        #expect(tasks.isEmpty)
        #expect(states.count == 1)

        #expect(
            state.lastGeneratedDate ==
            Calendar.current.startOfDay(for: monday)
        )
    }
}

import Foundation
import SwiftData
import Testing
@testable import Recursive

@MainActor
struct ReviewCalendarTests {
    private func date(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
        try #require(Calendar.current.date(from: DateComponents(year: year, month: month, day: day)))
    }

    @Test func alignmentAndMonthLengths() throws {
        for (year, month, spaces, count) in [
            (2026, 6, 0, 30), (2026, 2, 6, 28), (2024, 2, 3, 29),
            (2025, 2, 5, 28), (2026, 4, 2, 30), (2026, 8, 5, 31)
        ] {
            let review = try #require(ReviewCalendar(containing: date(year, month, 1)))
            #expect(review.leadingSpaces == spaces)
            #expect(review.days.count == count)
            #expect(review.days.map { Calendar.current.component(.day, from: $0) } == Array(1...count))
        }
    }

    @Test func transitions() throws {
        let december = try #require(ReviewCalendar(containing: date(2026, 12, 31)))
        let january = try #require(ReviewCalendar(containing: date(2027, 1, 31)))
        #expect(december.shifted(by: 1) == january.month.start)
        #expect(january.shifted(by: -1) == december.month.start)
        let february = try date(2027, 2, 1)
        #expect(january.shifted(by: 1) == february)
    }

    @Test func daylightSaving() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Australia/Adelaide"))
        for month in [4, 10] {
            let review = try #require(ReviewCalendar(containing: date(2026, month, 15), calendar: calendar))
            let days = review.days
            #expect(days.count == (month == 4 ? 30 : 31))
            #expect(days.allSatisfy { calendar.startOfDay(for: $0) == $0 })
            #expect(Set(days).count == days.count)
        }
    }

    @Test func independentRatesAndMissingDays() throws {
        let today = try date(2026, 6, 2)
        let yesterday = try date(2026, 6, 1)
        let tomorrow = try date(2026, 6, 3)
        let review = try #require(ReviewCalendar(containing: today))
        func task(_ category: TaskCategory, _ day: Date, _ completed: Bool) -> DailyTask {
            let plan = PlanTask(weekday: 1, category: category, content: "Example")
            let task = DailyTask(planTask: plan, date: day)
            task.isCompleted = completed
            return task
        }

        let unknown = task(.study, yesterday, true)
        unknown.category = "Other"
        let tasks = [
            task(.study, today, true), task(.study, today, false),
            task(.career, today, false), task(.fitness, today, true),
            task(.study, yesterday, false), task(.study, tomorrow, true), unknown
        ]
        let result = review.progress(for: tasks, today: today)
        #expect(result[today]?[.study] == 0.5)
        #expect(result[today]?[.career] == 0)
        #expect(result[today]?[.fitness] == 1)
        #expect(result[yesterday]?[.study] == 0)
        #expect(result[yesterday]?[.career] == nil)
        #expect(result[tomorrow] == nil)
        #expect(review.progress(for: [], today: today).isEmpty)
        tasks[1].isCompleted = true
        #expect(review.progress(for: tasks, today: today)[today]?[.study] == 1)
    }

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: PlanTask.self, DailyTask.self, TodoTask.self, AppState.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    @Test func monthlyQueryExcludesTodosAndAdjacentMonths() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let day = try date(2026, 6, 1)
        let review = try #require(ReviewCalendar(containing: day))
        let plan = PlanTask(weekday: 1, category: .career, content: "Read")
        for date in [try date(2026, 5, 31), day, try date(2026, 6, 30), review.month.end] {
            context.insert(DailyTask(planTask: plan, date: date))
        }
        let todo = TodoTask(content: "Excluded")
        todo.createdAt = day
        todo.completedAt = day
        todo.isCompleted = true
        context.insert(todo)
        try context.save()

        let tasks = try context.fetch(FetchDescriptor(predicate: review.taskFilter))
        #expect(tasks.count == 2)
        let progress = review.progress(for: tasks, today: review.month.end)
        #expect(progress.count == 2)
        #expect(progress[day]?[.career] == 0)
        #expect(!context.hasChanges)
        #expect(try context.fetchCount(FetchDescriptor<DailyTask>()) == 4)
    }

    @Test func historySurvivesPlanChanges() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let service = DailyTaskService(modelContext: context)
        let monday = try date(2026, 6, 1)
        let tuesday = try date(2026, 6, 2)
        let plan = PlanTask(weekday: 1, category: .study, content: "Original")
        context.insert(plan)
        context.insert(PlanTask(weekday: 2, category: .fitness, content: "Run"))
        try context.save()
        try service.refresh(now: monday)
        let review = try #require(ReviewCalendar(containing: monday))
        let descriptor = FetchDescriptor(predicate: review.taskFilter)
        let original = try #require(context.fetch(descriptor).first)
        original.isCompleted = true
        original.completedAt = monday
        try context.save()
        try service.refresh(now: tuesday)
        let before = review.progress(for: try context.fetch(descriptor), today: tuesday)
        #expect(before[monday]?[.study] == 1)

        plan.category = TaskCategory.career.rawValue
        plan.content = "Changed"
        try service.refresh(now: tuesday)
        context.delete(plan)
        try service.refresh(now: tuesday)

        let tasks = try ModelContext(container).fetch(descriptor)
        let snapshot = try #require(tasks.first { $0.date == monday })
        #expect(tasks.count == 2)
        #expect(snapshot.content == "Original")
        #expect(snapshot.category == TaskCategory.study.rawValue)
        #expect(snapshot.isCompleted)
        #expect(snapshot.completedAt == monday)
        let after = review.progress(for: tasks, today: tuesday)
        #expect(after[monday]?[.study] == before[monday]?[.study])
    }
}

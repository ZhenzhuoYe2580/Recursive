import Foundation
import SwiftData

struct DailyProgress {
    private var counts: [TaskCategory: (completed: Int, total: Int)] = [:]

    mutating func record(_ category: TaskCategory, completed: Bool) {
        counts[category, default: (0, 0)].total += 1
        if completed {
            counts[category]?.completed += 1
        }
    }

    subscript(category: TaskCategory) -> Double? {
        guard let count = counts[category], count.total > 0 else { return nil }
        return Double(count.completed) / Double(count.total)
    }
}

struct ReviewCalendar {
    let calendar: Calendar
    let month: DateInterval

    init?(containing date: Date, calendar: Calendar = .current) {
        guard let month = calendar.dateInterval(of: .month, for: date) else { return nil }
        self.calendar = calendar
        self.month = month
    }

    var leadingSpaces: Int {
        // Foundation numbers Sunday as 1. The grid starts on Monday.
        (calendar.component(.weekday, from: month.start) + 5) % 7
    }

    var days: [Date] {
        guard let range = calendar.range(of: .day, in: .month, for: month.start) else { return [] }
        return (0..<range.count).compactMap {
            calendar.date(byAdding: .day, value: $0, to: month.start)
        }
    }

    func shifted(by months: Int) -> Date? {
        calendar.date(byAdding: .month, value: months, to: month.start)
    }

    var taskFilter: Predicate<DailyTask> {
        let start = month.start
        let end = month.end
        return #Predicate<DailyTask> { $0.date >= start && $0.date < end }
    }

    func progress(for tasks: [DailyTask], today: Date) -> [Date: DailyProgress] {
        let cutoff = calendar.startOfDay(for: today)
        var result: [Date: DailyProgress] = [:]
        for task in tasks {
            let day = calendar.startOfDay(for: task.date)
            guard day <= cutoff, let category = TaskCategory(rawValue: task.category) else { continue }
            result[day, default: DailyProgress()].record(category, completed: task.isCompleted)
        }
        return result
    }
}

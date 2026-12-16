import SwiftUI
import SwiftData

struct ReviewView: View {
    let today: Date
    // A nil selection follows the current month across midnight.
    @State private var selectedMonth: Date?

    var body: some View {
        NavigationStack {
            ScrollView {
                if let review = ReviewCalendar(containing: selectedMonth ?? today) {
                    VStack(spacing: 20) {
                        HStack {
                            Button("Previous month", systemImage: "chevron.left") {
                                move(review, by: -1)
                            }
                            Spacer()
                            Text(review.month.start, format: .dateTime.month(.wide).year())
                                .font(.headline)
                            Spacer()
                            Button("Next month", systemImage: "chevron.right") {
                                move(review, by: 1)
                            }
                        }
                        .labelStyle(.iconOnly)
                        .buttonBorderShape(.circle)
                        .buttonStyle(.bordered)

                        ReviewMonth(review: review, today: today)
                        Divider()
                        HStack(spacing: 16) {
                            ForEach(TaskCategory.allCases, id: \.self) { category in
                                HStack(spacing: 5) {
                                    Circle().fill(category.color).frame(width: 9, height: 9)
                                    Text(category.rawValue)
                                }
                            }
                        }
                        .font(.caption)
                    }
                    .padding()
                }
            }
            .navigationTitle("Review")
        }
    }

    private func move(_ review: ReviewCalendar, by offset: Int) {
        guard let next = review.shifted(by: offset) else { return }
        selectedMonth = review.calendar.isDate(next, equalTo: today, toGranularity: .month) ? nil : next
    }
}

private struct ReviewMonth: View {
    let review: ReviewCalendar
    let today: Date
    @Query private var tasks: [DailyTask]

    init(review: ReviewCalendar, today: Date) {
        self.review = review
        self.today = today
        _tasks = Query(filter: review.taskFilter)
    }

    var body: some View {
        let progress = review.progress(for: tasks, today: today)
        let symbols = review.calendar.shortStandaloneWeekdaySymbols
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 12) {
            ForEach(0..<7) { index in
                Text(symbols[(index + 1) % 7])
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            ForEach(0..<review.leadingSpaces, id: \.self) { _ in
                Color.clear.frame(height: 1)
            }
            ForEach(review.days, id: \.self) { date in
                ReviewDay(
                    date: date,
                    isToday: review.calendar.isDate(date, inSameDayAs: today),
                    isFuture: date > today,
                    progress: progress[date]
                )
            }
        }
    }
}

private struct ReviewDay: View {
    let date: Date
    let isToday: Bool
    let isFuture: Bool
    let progress: DailyProgress?

    var body: some View {
        VStack(spacing: 4) {
            Text(date, format: .dateTime.day())
                .font(.subheadline.monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(minWidth: 26, minHeight: 26)
                .foregroundStyle(isToday ? Color.white : isFuture ? Color.secondary : Color.primary)
                .background {
                    if isToday {
                        Circle().fill(Color.accentColor)
                    }
                }
            ActivityRings(study: progress?[.study], career: progress?[.career], fitness: progress?[.fitness])
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(date, format: .dateTime.weekday(.wide).day().month().year()))
        .accessibilityValue(TaskCategory.allCases.compactMap { category in
            progress?[category].map { "\(category.rawValue) \($0.formatted(.percent))" }
        }.joined(separator: ", "))
    }
}

#Preview {
    ReviewView(today: Date())
        .modelContainer(for: DailyTask.self, inMemory: true)
}

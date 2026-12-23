//
//  TodayView.swift
//  Recursive
//
//  Created by Zhenzhuo Ye on 8/12/2026.
//




import SwiftUI
import SwiftData
import UIKit

struct TodayView: View {

    // MARK: - Environment

    @Environment(\.modelContext)
    private var modelContext

    @Environment(\.scenePhase)
    private var scenePhase

    // MARK: - Database

    @Query(sort: \DailyTask.sortOrder)
    private var dailyTasks: [DailyTask]

    @Query(sort: \TodoTask.createdAt)
    private var todoTasks: [TodoTask]

    // MARK: - UI State

    @State private var currentDate = Date()
    @State private var isAddingTodo = false
    @State private var todoDraft = ""
    @State private var editorFrame = CGRect.zero
    @State private var saveError: String?

    @FocusState private var isTodoFocused: Bool

    // MARK: - Main View

    var body: some View {
        NavigationStack {
            List {
                dateHeader

                ForEach(
                    TaskCategory.allCases,
                    id: \.self
                ) { category in
                    categorySection(category)
                }

                todoSection
            }
            .listStyle(.insetGrouped)
            .cancelOnOutsideTap(
                isEditing: isAddingTodo,
                editorFrame: editorFrame,
                cancel: cancelTodoInput
            )
            .navigationTitle("Today")
            .onAppear {
                TaskCompletionFeedback.shared.prepare()
            }
            .onChange(
                of: scenePhase,
                initial: true
            ) { _, phase in
                if phase == .active {
                    currentDate = Date()
                }
            }
            .onReceive(
                NotificationCenter.default.publisher(
                    for: .NSCalendarDayChanged
                )
            ) { _ in
                currentDate = Date()
            }
            .onReceive(
                NotificationCenter.default.publisher(
                    for: UIApplication.significantTimeChangeNotification
                )
            ) { _ in
                currentDate = Date()
            }
            .alert(
                "Unable to save",
                isPresented: Binding(
                    get: { saveError != nil },
                    set: {
                        if !$0 {
                            saveError = nil
                        }
                    }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(saveError ?? "")
            }
        }
    }

    // MARK: - Date Header

    private var dateHeader: some View {
        let progress = todayTasks.reduce(into: DailyProgress()) { result, task in
            if let category = TaskCategory(rawValue: task.category) {
                result.record(category, completed: task.isCompleted)
            }
        }

        return HStack {
            Text(
                currentDate.formatted(
                    .dateTime
                        .weekday(.wide)
                        .month(.wide)
                        .day()
                )
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)

            if TaskCategory.allCases.contains(where: { progress[$0] != nil }) {
                Spacer()
                ActivityRings(
                    study: progress[.study],
                    career: progress[.career],
                    fitness: progress[.fitness],
                    size: 80,
                    animated: true
                )
                .id(Calendar.current.startOfDay(for: currentDate))
                .accessibilityHidden(true)
            }
        }
        .listRowBackground(Color.clear)
        .listRowInsets(
            EdgeInsets(
                top: 0,
                leading: 0,
                bottom: 0,
                trailing: 0
            )
        )
    }

    // MARK: - Today's Tasks

    private var todayTasks: [DailyTask] {
        dailyTasks.filter {
            Calendar.current.isDate(
                $0.date,
                inSameDayAs: currentDate
            )
        }
    }

    private func tasks(
        for category: TaskCategory
    ) -> [DailyTask] {
        todayTasks.filter {
            $0.category == category.rawValue
        }
    }

    // MARK: - Category Section

    private func categorySection(
        _ category: TaskCategory
    ) -> some View {

        let categoryTasks = tasks(for: category)

        let completedCount = categoryTasks.filter {
            $0.isCompleted
        }.count

        return Section {
            if categoryTasks.isEmpty {
                Text("No tasks")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(categoryTasks) { task in
                    TaskCheckbox(
                        content: task.content,
                        isCompleted: task.isCompleted
                    ) {
                        toggleDailyTask(task)
                    }
                }
            }
        } header: {
            HStack {
                Circle()
                    .fill(category.color)
                    .frame(width: 8, height: 8)

                Text(category.rawValue)

                Spacer()

                Text(
                    "\(completedCount)/\(categoryTasks.count)"
                )
                .monospacedDigit()
            }
        }
    }

    // MARK: - Toggle Daily Task

    private func toggleDailyTask(
        _ task: DailyTask
    ) {
        guard Calendar.current.isDateInToday(task.date)
        else {
            currentDate = Date()
            return
        }

        task.isCompleted.toggle()

        task.completedAt = task.isCompleted
            ? Date()
            : nil

        if saveChanges(), task.isCompleted {
            TaskCompletionFeedback.shared.play()
        }
    }

    // MARK: - To-do Filtering

    private var visibleTodos: [TodoTask] {
        todoTasks.filter { task in
            if !task.isCompleted {
                return true
            }

            guard let completedAt = task.completedAt
            else {
                return false
            }

            return Calendar.current.isDate(
                completedAt,
                inSameDayAs: currentDate
            )
        }
    }

    // MARK: - To-do Section

    private var todoSection: some View {
        Section {
            ForEach(visibleTodos) { task in
                TaskCheckbox(
                    content: task.content,
                    isCompleted: task.isCompleted
                ) {
                    toggleTodoTask(task)
                }
            }
            .onDelete(perform: deleteTodos)

            if isAddingTodo {
                todoInputRow
            } else if visibleTodos.isEmpty {
                Text("No to-dos")
                    .foregroundStyle(.secondary)
            }

        } header: {
            HStack {
                Text("To-do")

                Spacer()

                Button {
                    isAddingTodo = true
                } label: {
                    Image(systemName: "plus")
                        .font(.body)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add to-do")
            }
        }
    }

    // MARK: - Inline To-do Input

    private var todoInputRow: some View {
        HStack {
            TextField(
                "New to-do",
                text: $todoDraft
            )
            .focused($isTodoFocused)
            .submitLabel(.done)
            .onSubmit(addTodo)

            Button(action: addTodo) {
                Image(
                    systemName: "checkmark.circle.fill"
                )
                .foregroundStyle(.green)
            }
            .buttonStyle(.plain)
            .disabled(cleanedTodo.isEmpty)

            Button {
                cancelTodoInput()
            } label: {
                Image(systemName: "xmark.circle")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
            editorFrame = $0
        }
        .onAppear {
            isTodoFocused = true
        }
    }

    private var cleanedTodo: String {
        todoDraft.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
    }

    // MARK: - Create To-do

    private func addTodo() {
        guard !cleanedTodo.isEmpty else {
            return
        }

        let task = TodoTask(
            content: cleanedTodo
        )

        modelContext.insert(task)

        if saveChanges() {
            cancelTodoInput()
        }
    }

    // MARK: - Toggle To-do

    private func toggleTodoTask(
        _ task: TodoTask
    ) {
        task.isCompleted.toggle()

        task.completedAt = task.isCompleted
            ? Date()
            : nil

        if saveChanges(), task.isCompleted {
            TaskCompletionFeedback.shared.play()
        }
    }

    // MARK: - Delete To-do

    private func deleteTodos(
        at offsets: IndexSet
    ) {
        let tasks = visibleTodos

        for index in offsets {
            modelContext.delete(tasks[index])
        }

        _ = saveChanges()
    }

    // MARK: - Helpers

    private func cancelTodoInput() {
        todoDraft = ""
        isAddingTodo = false
        isTodoFocused = false
    }

    // MARK: - Persistence

    @discardableResult
    private func saveChanges() -> Bool {
        do {
            try modelContext.save()
            return true
        } catch {
            modelContext.rollback()
            saveError = error.localizedDescription
            return false
        }
    }
}

#Preview {
    TodayView()
        .modelContainer(
            for: [
                DailyTask.self,
                TodoTask.self
            ],
            inMemory: true
        )
}

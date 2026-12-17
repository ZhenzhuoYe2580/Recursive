//
//  PlanView.swift
//  Recursive
//
//  Created by Zhenzhuo Ye on 8/12/2026.
//


import SwiftUI
import SwiftData

struct PlanView: View {

    // MARK: - Database

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PlanTask.sortOrder)
    private var planTasks: [PlanTask]

    // MARK: - UI State

    @State private var selectedWeekday = 1
    @State private var addingCategory: TaskCategory?
    @State private var editingTaskID: UUID?
    @State private var draftContent = ""
    @State private var editorFrame = CGRect.zero
    @State private var saveError: String?

    @FocusState private var isInputFocused: Bool

    private let weekdays = [
        "Mon", "Tue", "Wed", "Thu",
        "Fri", "Sat", "Sun"
    ]

    // MARK: - Main View

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                weekdaySelector

                List {
                    ForEach(
                        TaskCategory.allCases,
                        id: \.self
                    ) { category in
                        categorySection(category)
                    }
                }
                .listStyle(.insetGrouped)
            }
            .contentShape(Rectangle())
            .cancelOnOutsideTap(
                isEditing: addingCategory != nil || editingTaskID != nil,
                editorFrame: editorFrame,
                cancel: cancelInput
            )
            .navigationTitle("Plan")
            .alert(
                "Unable to save",
                isPresented: Binding(
                    get: { saveError != nil },
                    set: { if !$0 { saveError = nil } }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(saveError ?? "")
            }
        }
    }

    // MARK: - Weekday Selector

    private var weekdaySelector: some View {
        HStack(spacing: 6) {
            ForEach(1...7, id: \.self) { day in
                Button {
                    cancelInput()
                    selectedWeekday = day
                } label: {
                    Text(weekdays[day - 1])
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(
                            selectedWeekday == day
                            ? Color.white
                            : Color.primary
                        )
                        .background(
                            selectedWeekday == day
                            ? Color.accentColor
                            : Color.secondary.opacity(0.1)
                        )
                        .clipShape(
                            RoundedRectangle(cornerRadius: 10)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding()
    }

    // MARK: - Category Section

    private func categorySection(
        _ category: TaskCategory
    ) -> some View {
        Section {
            ForEach(tasks(for: category)) { task in
                taskRow(task)
            }
            .onDelete { offsets in
                let rows = tasks(for: category)
                deleteTasks(offsets.map { rows[$0] })
            }

            if addingCategory == category {
                inputRow {
                    addTask(category: category)
                }
            } else if tasks(for: category).isEmpty {
                Text("No tasks")
                    .foregroundStyle(.secondary)
            }

        } header: {
            HStack {
                Circle()
                    .fill(category.color)
                    .frame(width: 8, height: 8)

                Text(category.rawValue)

                Spacer()

                Button {
                    beginAdding(category)
                } label: {
                    Image(systemName: "plus")
                        .font(.body)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    "Add \(category.rawValue) task"
                )
            }
        }
    }

    // MARK: - Task Row

    private func taskRow(
        _ task: PlanTask
    ) -> some View {
        Group {
            if editingTaskID == task.id {
                inputRow {
                    updateTask(task)
                }
            } else {
                Button {
                    beginEditing(task)
                } label: {
                    Text(task.content)
                        .foregroundStyle(.primary)
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button("Edit", systemImage: "pencil") {
                        beginEditing(task)
                    }
                    Button("Copy to every day", systemImage: "calendar.badge.plus") {
                        copyToEveryDay(task)
                    }
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        deleteTasks([task])
                    }
                }
            }
        }
    }

    // MARK: - Inline Input

    private func inputRow(
        onSave: @escaping () -> Void
    ) -> some View {
        HStack {
            TextField(
                "Task name",
                text: $draftContent
            )
            .focused($isInputFocused)
            .submitLabel(.done)
            .onSubmit(onSave)

            Button(action: onSave) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
            .buttonStyle(.plain)
            .disabled(cleanedContent.isEmpty)

            Button {
                cancelInput()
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
            isInputFocused = true
        }
    }

    // MARK: - Data Filtering

    private func tasks(
        for category: TaskCategory
    ) -> [PlanTask] {
        planTasks.filter {
            $0.weekday == selectedWeekday &&
            $0.category == category.rawValue
        }
    }

    private var cleanedContent: String {
        draftContent.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
    }

    // MARK: - Create

    private func beginAdding(
        _ category: TaskCategory
    ) {
        cancelInput()
        addingCategory = category
    }

    private func addTask(
        category: TaskCategory
    ) {
        guard preparePlanMutation() else {
            return
        }
        
        guard !cleanedContent.isEmpty else {
            return
        }

        let nextOrder =
            (tasks(for: category)
                .map(\.sortOrder)
                .max() ?? -1) + 1

        let task = PlanTask(
            weekday: selectedWeekday,
            category: category,
            content: cleanedContent,
            sortOrder: nextOrder
        )

        modelContext.insert(task)

        if saveChanges() {
            cancelInput()
        }
    }

    // MARK: - Update

    private func beginEditing(
        _ task: PlanTask
    ) {
        cancelInput()
        editingTaskID = task.id
        draftContent = task.content
    }

    private func updateTask(
        _ task: PlanTask
    ) {
        guard preparePlanMutation() else {
            return
        }
        
        guard !cleanedContent.isEmpty else {
            return
        }

        task.content = cleanedContent

        if saveChanges() {
            cancelInput()
        }
    }

    // MARK: - Copy

    private func copyToEveryDay(_ task: PlanTask) {
        guard preparePlanMutation() else { return }

        do {
            try Self.insertMissingCopies(of: task, into: modelContext)
            saveChanges()
        } catch {
            modelContext.rollback()
            saveError = error.localizedDescription
        }
    }

    static func insertMissingCopies(
        of task: PlanTask,
        into context: ModelContext
    ) throws {
        guard let category = TaskCategory(rawValue: task.category) else { return }
        let plans = try context.fetch(FetchDescriptor<PlanTask>())

        for day in 1...7 where day != task.weekday {
            let rows = plans.filter {
                $0.weekday == day && $0.category == task.category
            }
            guard !rows.contains(where: { $0.content == task.content }) else { continue }

            context.insert(PlanTask(
                weekday: day,
                category: category,
                content: task.content,
                sortOrder: (rows.map(\.sortOrder).max() ?? -1) + 1
            ))
        }
    }

    // MARK: - Delete

    private func deleteTasks(_ tasks: [PlanTask]) {
        guard preparePlanMutation() else { return }

        for task in tasks {
            if editingTaskID == task.id {
                cancelInput()
            }

            modelContext.delete(task)
        }

        _ = saveChanges()
    }

    // MARK: - Persistence
    
    private func preparePlanMutation() -> Bool {
        do {
            try DailyTaskService(
                modelContext: modelContext
            ).refresh()

            return true
        } catch {
            saveError = error.localizedDescription
            return false
        }
    }



    @discardableResult
    private func saveChanges() -> Bool {
        do {
            let service = DailyTaskService(
                modelContext: modelContext
            )

            try service.refresh()

            return true
        } catch {
            modelContext.rollback()
            saveError = error.localizedDescription
            return false
        }
    }


    // MARK: - Helpers

    private func cancelInput() {
        addingCategory = nil
        editingTaskID = nil
        draftContent = ""
        isInputFocused = false
    }

}

#Preview {
    PlanView()
        .modelContainer(
            for: PlanTask.self,
            inMemory: true
        )
}

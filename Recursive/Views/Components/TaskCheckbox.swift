//
//  TaskCheckbox.swift
//  Recursive
//
//  Created by Zhenzhuo Ye on 8/12/2026.
//


import SwiftUI

struct TaskCheckbox: View {

    let content: String
    let isCompleted: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 12) {
                Image(
                    systemName: isCompleted
                    ? "checkmark.square.fill"
                    : "square"
                )
                .font(.title3)
                .foregroundStyle(
                    isCompleted
                    ? Color.accentColor
                    : Color.secondary
                )

                Text(content)
                    .strikethrough(isCompleted)
                    .foregroundStyle(
                        isCompleted
                        ? Color.secondary
                        : Color.primary
                    )
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 0)
            }
            .frame(minHeight: 32)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(content)
        .accessibilityValue(
            isCompleted ? "Completed" : "Incomplete"
        )
    }
}

#Preview {
    VStack {
        TaskCheckbox(
            content: "练习20道RS",
            isCompleted: false,
            onToggle: {}
        )

        TaskCheckbox(
            content: "哑铃卧推20次",
            isCompleted: true,
            onToggle: {}
        )
    }
    .padding()
}

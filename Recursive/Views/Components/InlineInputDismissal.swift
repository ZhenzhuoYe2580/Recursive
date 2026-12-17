import SwiftUI

extension View {
    func cancelOnOutsideTap(
        isEditing: Bool,
        editorFrame: CGRect,
        cancel: @escaping () -> Void
    ) -> some View {
        // Give controls priority and exclude the entire editor, including disabled buttons.
        gesture(
            SpatialTapGesture(coordinateSpace: .global)
                .onEnded { tap in
                    guard !editorFrame.insetBy(dx: -10, dy: -10).contains(tap.location) else {
                        return
                    }
                    cancel()
                },
            isEnabled: isEditing
        )
    }
}

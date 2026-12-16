import SwiftUI

struct ActivityRings: View {
    let study: Double?
    let career: Double?
    let fitness: Double?

    var body: some View {
        ZStack {
            ring(study, category: .study, diameter: 30)
            ring(career, category: .career, diameter: 22)
            ring(fitness, category: .fitness, diameter: 14)
        }
        .frame(width: 30, height: 30)
    }

    @ViewBuilder
    private func ring(_ progress: Double?, category: TaskCategory, diameter: CGFloat) -> some View {
        if let progress {
            ZStack {
                Circle().stroke(category.color.opacity(0.18), lineWidth: 3)
                if progress >= 1 {
                    Circle().stroke(category.color, lineWidth: 3)
                } else if progress > 0 {
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(category.color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
            }
            .frame(width: diameter - 3, height: diameter - 3)
        }
    }
}

#Preview {
    VStack {
        ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
            HStack {
                ActivityRings(study: 0, career: 0, fitness: 0)
                ActivityRings(study: 0.75, career: 0.5, fitness: 0.25)
                ActivityRings(study: 1, career: 1, fitness: 1)
                ActivityRings(study: nil, career: 1, fitness: 0)
                ActivityRings(study: nil, career: nil, fitness: nil)
            }
            .padding()
            .background(.background)
            .environment(\.colorScheme, scheme)
        }
    }
}

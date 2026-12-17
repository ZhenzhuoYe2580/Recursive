import SwiftUI

struct ActivityRings: View {
    let study: Double?
    let career: Double?
    let fitness: Double?

    var size: CGFloat = 30
    var animated = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            ring(study, category: .study, diameter: size)
            ring(career, category: .career, diameter: size * 22 / 30)
            ring(fitness, category: .fitness, diameter: size * 14 / 30)
        }
        .frame(width: size, height: size)
    }

    @ViewBuilder
    private func ring(_ progress: Double?, category: TaskCategory, diameter: CGFloat) -> some View {
        if let progress {
            let lineWidth = size / 10
            ZStack {
                Circle().stroke(category.color.opacity(0.18), lineWidth: lineWidth)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(category.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(animated && !reduceMotion ? .smooth(duration: 0.3) : nil, value: progress)
            }
            .frame(width: diameter - lineWidth, height: diameter - lineWidth)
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

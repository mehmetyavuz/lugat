import SwiftUI

/// A horizontal dotted leader, as between entries of a printed index.
struct DottedRule: View {
    var color: Color = .leader

    var body: some View {
        GeometryReader { proxy in
            Path { path in
                path.move(to: CGPoint(x: 0, y: 0.5))
                path.addLine(to: CGPoint(x: proxy.size.width, y: 0.5))
            }
            .stroke(color, style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [1, 3]))
        }
        .frame(height: 1)
        .accessibilityHidden(true)
    }
}

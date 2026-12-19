import SwiftUI

/// Solid ink button with tracked uppercase type ("PAYLAŞ").
struct InkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.lugat(.textSemibold, 13, relativeTo: .footnote))
            .tracking(1.8)
            .foregroundStyle(Color.canvas)
            .padding(.horizontal, 22)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(Color.ink, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.button))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

/// Hairline-outlined ink button ("TEMİZLE").
struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.lugat(.textSemibold, 13, relativeTo: .footnote))
            .tracking(1.8)
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 22)
            .frame(minHeight: DesignTokens.minTapHeight)
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radius.button)
                    .strokeBorder(Color.ink, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

extension ButtonStyle where Self == InkButtonStyle {
    static var ink: InkButtonStyle { InkButtonStyle() }
}

extension ButtonStyle where Self == OutlineButtonStyle {
    static var outline: OutlineButtonStyle { OutlineButtonStyle() }
}

#Preview {
    VStack(spacing: 16) {
        Button("PAYLAŞ") {}.buttonStyle(.ink)
        Button("TEMİZLE") {}.buttonStyle(.outline)
    }
    .padding()
    .screenCanvas()
}

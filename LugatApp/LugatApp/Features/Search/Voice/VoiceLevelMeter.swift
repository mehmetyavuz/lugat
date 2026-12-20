import SwiftUI

/// The listening meter, drawn like a printed ruler ("cetvel"): 24 hairline
/// ticks, every sixth one tall; the ticks up to the current loudness turn
/// cherry. No glow, no scaling.
struct VoiceLevelMeter: View {
    /// Loudness, 0…1.
    let level: Float

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let tickCount = 24

    var body: some View {
        let lit = litTicks
        HStack(alignment: .top, spacing: 0) {
            ForEach(0..<Self.tickCount, id: \.self) { index in
                Rectangle()
                    .fill(index < lit ? Color.cherry : Color.rule)
                    .frame(width: 1, height: index % 6 == 0 ? 6 : 4)
                if index < Self.tickCount - 1 { Spacer(minLength: 0) }
            }
        }
        .frame(height: 6, alignment: .top)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: lit)
        .accessibilityHidden(true)
    }

    /// With Reduce Motion the level moves in four coarse steps.
    private var litTicks: Int {
        let clamped = Double(min(max(level, 0), 1))
        if reduceMotion {
            return Int((clamped * 4).rounded()) * Self.tickCount / 4
        }
        return Int((clamped * Double(Self.tickCount)).rounded())
    }
}

#Preview {
    VStack(spacing: 20) {
        VoiceLevelMeter(level: 0)
        VoiceLevelMeter(level: 0.4)
        VoiceLevelMeter(level: 1)
    }
    .padding()
    .screenCanvas()
}

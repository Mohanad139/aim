import SwiftUI

struct ActiveSessionAnimationSettings: Equatable {
  static let defaultValue = ActiveSessionAnimationSettings(
    petalCount: 8,
    visibility: 1.15,
    petalWidth: 0.9,
    petalLength: 1.08,
    bloomScale: 1,
    centerOpening: 44,
    breathingDuration: 18
  )

  var petalCount: Double
  var visibility: Double
  var petalWidth: Double
  var petalLength: Double
  var bloomScale: Double
  var centerOpening: Double
  var breathingDuration: Double
}

struct ActiveSessionPetalView: View {
  @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion

  let color: Color
  let settings: ActiveSessionAnimationSettings
  var timerTick: Int? = nil

  private var petalCount: Int {
    max(Int(settings.petalCount.rounded()), 1)
  }

  /// Concentric reticles; one ring at a time breathes brighter as the timer ticks.
  private var ringCount: Int {
    min(max(petalCount / 2, 2), 4)
  }

  var body: some View {
    GeometryReader { geometry in
      let side = min(geometry.size.width, geometry.size.height) * CGFloat(settings.bloomScale)
      let opening = CGFloat(settings.centerOpening) * 2
      let step = max((side - opening) / CGFloat(ringCount), 1)

      ZStack {
        ForEach(0..<ringCount, id: \.self) { index in
          let breathing = breathingProgress(for: index, at: timerTick)
          let diameter = opening + step * CGFloat(index + 1)

          PetalReticleArcs()
            .stroke(
              color,
              style: StrokeStyle(
                lineWidth: max(2, 6 * CGFloat(settings.petalWidth) - CGFloat(index)),
                lineCap: .round)
            )
            .frame(width: diameter, height: diameter)
            .rotationEffect(.degrees(index.isMultiple(of: 2) ? 0 : 45))
            .scaleEffect(1 + 0.03 * breathing * CGFloat(settings.petalLength))
            .opacity(
              min((0.22 + 0.4 * Double(breathing)) * settings.visibility, 0.82)
                * (1 - Double(index) * 0.12)
            )
        }
      }
      .frame(width: geometry.size.width, height: geometry.size.height)
      .animation(accessibilityReduceMotion || timerTick == nil ? nil : .default, value: timerTick)
    }
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  private func breathingProgress(for index: Int, at timerTick: Int?) -> CGFloat {
    guard let timerTick, !accessibilityReduceMotion else { return 0 }

    let cycleDuration = max(Int(settings.breathingDuration.rounded()), 1)
    let cycleTick = timerTick % cycleDuration
    let cycleProgress = Double(cycleTick) / Double(cycleDuration)
    let petalProgress = cycleProgress * Double(ringCount)
    let activePetal = min(Int(petalProgress), ringCount - 1)

    guard index == activePetal else { return 0 }

    let localProgress = petalProgress - Double(activePetal)
    return CGFloat((1 - cos(localProgress * 2 * Double.pi)) / 2)
  }
}

/// Copy of the reticle arc geometry. This file is also compiled into the widget extension,
/// which does not include AimDesign.swift.
private struct PetalReticleArcs: Shape {
  func path(in rect: CGRect) -> Path {
    let r = min(rect.width, rect.height) / 2 * (330.0 / 372.0)
    let center = CGPoint(x: rect.midX, y: rect.midY)
    let halfGap = (120.0 / 330.0) / 2
    let drawn = .pi / 2 - 2 * halfGap
    var path = Path()
    for q in 0..<4 {
      let start = Double(q) * .pi / 2 + halfGap - .pi / 2
      path.move(to: CGPoint(x: center.x + r * cos(start), y: center.y + r * sin(start)))
      path.addRelativeArc(
        center: center, radius: r, startAngle: .radians(start), delta: .radians(drawn))
    }
    return path
  }
}

#Preview("Petals at rest") {
  ActiveSessionPetalView(color: .purple, settings: .defaultValue)
    .frame(width: 360, height: 300)
    .background(Color(red: 0x14 / 255, green: 0x11 / 255, blue: 0x0F / 255))
}

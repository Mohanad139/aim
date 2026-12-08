import SwiftUI
import UIKit

/// Aim's visual language: ink surfaces, cream text, one accent (the theme color),
/// and the reticle mark as the recurring shape.
enum AimPalette {
  /// Page background: ink in dark mode, cream paper in light mode.
  static let ink = adaptive(dark: 0x14110F, light: 0xFBF6EF)
  /// Cards and rows.
  static let inkRaised = adaptive(dark: 0x1D1916, light: 0xFFFFFF)
  /// Tracks, empty bars, pressed states.
  static let inkHigh = adaptive(dark: 0x27221E, light: 0xEFE7DC)
  static let hairline = Color(
    uiColor: UIColor { $0.userInterfaceStyle == .dark
      ? UIColor.white.withAlphaComponent(0.08) : UIColor.black.withAlphaComponent(0.08) })
  /// Primary text.
  static let cream = adaptive(dark: 0xFBF6EF, light: 0x14110F)
  static let muted = cream.opacity(0.58)
  static let faint = cream.opacity(0.3)
  /// Text and icons drawn on top of the accent color. Always dark, in both modes.
  static let onAccent = Color(uiColor: UIColor(rgb: 0x14110F))

  private static func adaptive(dark: Int, light: Int) -> Color {
    Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(rgb: dark) : UIColor(rgb: light) })
  }
}

extension UIColor {
  convenience init(rgb: Int) {
    self.init(
      red: CGFloat((rgb >> 16) & 0xFF) / 255, green: CGFloat((rgb >> 8) & 0xFF) / 255,
      blue: CGFloat(rgb & 0xFF) / 255, alpha: 1)
  }
}

/// User choice in Settings: follow the system, or force light or dark.
enum AimAppearance: String, CaseIterable, Identifiable {
  case system, light, dark
  var id: String { rawValue }
  var title: String {
    switch self {
    case .system: return "Match iPhone"
    case .light: return "Light"
    case .dark: return "Dark"
    }
  }
  var colorScheme: ColorScheme? {
    switch self {
    case .system: return nil
    case .light: return .light
    case .dark: return .dark
    }
  }
  var uiStyle: UIUserInterfaceStyle {
    switch self {
    case .system: return .unspecified
    case .light: return .light
    case .dark: return .dark
    }
  }
  static let storageKey = "aimAppearance"

  /// Sets the style on every window, so open sheets (like Settings) switch immediately and
  /// "Match iPhone" really returns to the system style. preferredColorScheme(nil) does neither.
  @MainActor func apply() {
    for scene in UIApplication.shared.connectedScenes {
      guard let windowScene = scene as? UIWindowScene else { continue }
      for window in windowScene.windows {
        UIView.transition(with: window, duration: 0.25, options: .transitionCrossDissolve) {
          window.overrideUserInterfaceStyle = uiStyle
        }
      }
    }
  }
}

extension Font {
  /// Wide display face used for titles and the big timer.
  static func aimDisplay(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
    .system(size: size, weight: weight).width(.expanded)
  }

  /// Small uppercase labels above sections.
  static let aimEyebrow = Font.system(size: 12, weight: .semibold).width(.expanded)
}

// MARK: - Reticle

/// The Aim mark: four arcs with gaps on the axes. Geometry matches docs/images/logo.svg
/// (radius 330, stroke 84, gap 120, in a 744 box).
struct ReticleArcs: Shape {
  /// 0...1, how much of each arc is drawn (used for progress and the lock-in animation).
  var fill: Double = 1

  var animatableData: Double {
    get { fill }
    set { fill = newValue }
  }

  func path(in rect: CGRect) -> Path {
    let r = min(rect.width, rect.height) / 2 * (330.0 / 372.0)
    let center = CGPoint(x: rect.midX, y: rect.midY)
    let halfGap = (120.0 / 330.0) / 2
    var path = Path()
    let full = .pi / 2 - 2 * halfGap
    let drawn = full * max(0, min(1, fill))
    guard drawn > 0 else { return path }
    for q in 0..<4 {
      // Arcs sit between the axes, so the gaps fall on the horizontal and vertical lines.
      let start = Double(q) * .pi / 2 + halfGap - .pi / 2
      path.move(to: CGPoint(x: center.x + r * cos(start), y: center.y + r * sin(start)))
      path.addRelativeArc(
        center: center, radius: r, startAngle: .radians(start), delta: .radians(drawn))
    }
    return path
  }
}

struct ReticleMark: View {
  var color: Color
  var dotColor: Color? = nil
  var fill: Double = 1

  var body: some View {
    GeometryReader { geo in
      let side = min(geo.size.width, geo.size.height)
      ZStack {
        ReticleArcs(fill: fill)
          .stroke(color, style: StrokeStyle(lineWidth: side * 84 / 744, lineCap: .round))
        Circle()
          .fill(dotColor ?? color)
          .frame(width: side * 240 / 744, height: side * 240 / 744)
      }
      .frame(width: side, height: side)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .aspectRatio(1, contentMode: .fit)
  }
}

/// Small round glyph used wherever legacy sticker art used to be.
struct AimGlyph: View {
  @EnvironmentObject private var themeManager: ThemeManager
  let systemName: String
  var size: CGFloat = 44
  var tint: Color? = nil
  var filled = false

  var body: some View {
    let color = tint ?? themeManager.themeColor
    ZStack {
      Circle()
        .fill(filled ? color : color.opacity(0.14))
      Circle()
        .strokeBorder(color.opacity(filled ? 0 : 0.45), lineWidth: 1)
      Image(systemName: systemName)
        .font(.system(size: size * 0.42, weight: .semibold))
        .foregroundStyle(filled ? AimPalette.onAccent : color)
    }
    .frame(width: size, height: size)
    .accessibilityHidden(true)
  }
}

// MARK: - Surfaces

struct AimCardModifier: ViewModifier {
  var padding: CGFloat = 16
  var radius: CGFloat = 22
  var highlighted = false
  @EnvironmentObject private var themeManager: ThemeManager

  func body(content: Content) -> some View {
    content
      .padding(padding)
      .background(AimPalette.inkRaised, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
      .overlay(
        RoundedRectangle(cornerRadius: radius, style: .continuous)
          .strokeBorder(
            highlighted ? themeManager.themeColor.opacity(0.6) : AimPalette.hairline, lineWidth: 1)
      )
  }
}

extension View {
  func aimCard(padding: CGFloat = 16, radius: CGFloat = 22, highlighted: Bool = false) -> some View {
    modifier(AimCardModifier(padding: padding, radius: radius, highlighted: highlighted))
  }

  /// Ink page background behind scroll content.
  func aimBackground() -> some View {
    background(AimPalette.ink.ignoresSafeArea())
  }
}

struct AimEyebrow: View {
  let text: String
  var trailing: AnyView? = nil

  init(_ text: String) { self.text = text }

  var body: some View {
    Text(text.uppercased())
      .font(.aimEyebrow)
      .tracking(1.2)
      .foregroundStyle(AimPalette.muted)
  }
}

/// Round icon button used in headers.
struct AimIconButton: View {
  let systemName: String
  let accessibilityLabel: String
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Image(systemName: systemName)
        .font(.system(size: 16, weight: .semibold))
        .foregroundStyle(AimPalette.cream)
        .frame(width: 40, height: 40)
        .background(AimPalette.inkRaised, in: Circle())
        .overlay(Circle().strokeBorder(AimPalette.hairline, lineWidth: 1))
    }
    .buttonStyle(.plain)
    .accessibilityLabel(accessibilityLabel)
  }
}

#Preview("Reticle") {
  VStack(spacing: 24) {
    ReticleMark(color: .orange).frame(width: 160)
    ReticleMark(color: .orange, fill: 0.5).frame(width: 80)
    HStack {
      AimGlyph(systemName: "wave.3.right")
      AimGlyph(systemName: "qrcode", filled: true)
    }
  }
  .padding()
  .aimBackground()
  .environmentObject(ThemeManager.shared)
}

// MARK: - Motion

/// Slow continuous rotation driven by the clock, not by a repeating animation, so state
/// updates (like the session timer ticking) never restart or stutter it.
struct AimSlowSpin: ViewModifier {
  var active: Bool
  var period: Double = 24
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    if active && !reduceMotion {
      TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
        let t = context.date.timeIntervalSinceReferenceDate
        content.rotationEffect(.degrees((t / period).truncatingRemainder(dividingBy: 1) * 360))
      }
    } else {
      content
    }
  }
}

extension View {
  func aimSlowSpin(_ active: Bool, period: Double = 24) -> some View {
    modifier(AimSlowSpin(active: active, period: period))
  }
}

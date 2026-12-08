import ActivityKit
import SwiftUI
import WidgetKit

struct AimWidgetAttributes: ActivityAttributes {
  public struct ContentState: Codable, Hashable {
    var startTime: Date
    var expectedEndTime: Date?
    var isBreakActive: Bool = false
    var breakStartTime: Date?
    var breakEndTime: Date?
    var usedBreakDurationInSeconds: TimeInterval = 0
    var isPauseActive: Bool = false
    var pauseStartTime: Date?
    var pauseEndTime: Date?

    // Optional so activities started before appearance customization still decode.
    var themeColorName: String?
    var appIconName: String?

    var themeColor: Color {
      ThemeManager.color(named: themeColorName)
    }

    var appIcon: AppIconOption {
      AppIconOption.allCases.first { $0.alternateIconName == appIconName } ?? .defaultIcon
    }

    var timer: SessionTimer {
      let focusStart = SessionTimeCalculator.focusStartTime(
        startTime: startTime, breakStartTime: breakStartTime, breakEndTime: breakEndTime,
        usedBreakDurationInSeconds: usedBreakDurationInSeconds)
      let start = isPauseActive ? pauseStartTime : isBreakActive ? breakStartTime : nil
      return SessionTimer(startTime: start ?? focusStart, endTime: expectedEndTime)
    }

    var countdownRange: ClosedRange<Date>? { timer.countdownRange }

    // expectedEndTime is the pause or break end while one is running, so the ring tracks that.
    var progressRange: ClosedRange<Date>? {
      guard isBreakActive || isPauseActive else { return nil }
      let start = isPauseActive ? pauseStartTime : breakStartTime
      guard let start, let expectedEndTime, expectedEndTime > max(start, .now) else { return nil }
      return start...expectedEndTime
    }
  }

  var name: String
  var message: String
}

@available(iOS 18.0, *)
struct AimWidgetLiveActivity: Widget {
  private let compactLogoSize: CGFloat = 24
  private let compactTimerWidth: CGFloat = 48
  private let compactTimerFontSize: CGFloat = 16
  private let expandedLogoSize: CGFloat = 30
  private let expandedTimerWidth: CGFloat = 76
  private let expandedTimerFontSize: CGFloat = 24
  private let minimalLogoSize: CGFloat = 18

  var body: some WidgetConfiguration {
    ActivityConfiguration(for: AimWidgetAttributes.self) { context in
      AimLiveActivityContentView(attributes: context.attributes, state: context.state)

    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          expandedIslandTitle(name: context.attributes.name, state: context.state)
        }

        DynamicIslandExpandedRegion(.trailing) {
          expandedIslandStatusView(for: context.state)
        }
      } compactLeading: {
        islandProgressIcon(for: context.state, size: compactLogoSize)
      } compactTrailing: {
        #if compiler(>=6.4)
          if #available(iOS 27.0, *) {
            WidthAwareCompactIslandContent { isWidthLimited in
              compactIslandStatusView(for: context.state, isWidthLimited: isWidthLimited)
            }
          } else {
            compactIslandStatusView(for: context.state)
          }
        #else
          compactIslandStatusView(for: context.state)
        #endif
      } minimal: {
        islandProgressIcon(for: context.state, size: minimalLogoSize)
      }
      .widgetURL(URL(string: "https://useaim.xyz"))
      .keylineTint(context.state.themeColor)
    }
    .supplementalActivityFamilies([.medium])
  }

  private func activityIcon(for state: AimWidgetAttributes.ContentState, size: CGFloat)
    -> some View
  {
    AimLiveActivityIcon(state: state)
      .frame(width: size, height: size)
      .accessibilityLabel("Aim")
  }

  private func expandedIslandTitle(name: String, state: AimWidgetAttributes.ContentState)
    -> some View
  {
    HStack(alignment: .center, spacing: 8) {
      activityIcon(for: state, size: expandedLogoSize)

      VStack(alignment: .leading, spacing: 1) {
        Text("Aim")
          .font(.system(size: 18, weight: .bold).width(.expanded))
          .foregroundColor(AimExtPalette.cream)
          .lineLimit(1)

        Text(name)
          .font(.system(size: 14, weight: .medium))
          .foregroundColor(AimExtPalette.muted)
          .lineLimit(1)
      }
    }
  }

  @ViewBuilder
  private func expandedIslandStatusView(
    for state: AimWidgetAttributes.ContentState
  ) -> some View {
    if state.isPauseActive {
      symbolStatusView("pause.fill", size: 30, tint: state.themeColor)
        .frame(width: expandedTimerWidth, alignment: .center)
    } else if state.isBreakActive {
      symbolStatusView("cup.and.saucer.fill", size: 30, tint: state.themeColor)
        .frame(width: expandedTimerWidth, alignment: .center)
    } else {
      expandedTimerText(for: state)
    }
  }

  @ViewBuilder
  private func compactIslandStatusView(
    for state: AimWidgetAttributes.ContentState,
    isWidthLimited: Bool = false
  ) -> some View {
    if state.isPauseActive {
      symbolStatusView("pause.fill", size: 20, tint: state.themeColor)
        .frame(width: isWidthLimited ? 20 : compactTimerWidth, alignment: .center)
        .accessibilityLabel("Paused")
    } else if state.isBreakActive {
      symbolStatusView("cup.and.saucer.fill", size: 20, tint: state.themeColor)
        .frame(width: isWidthLimited ? 20 : compactTimerWidth, alignment: .center)
        .accessibilityLabel("On a break")
    } else if isWidthLimited {
      Image(systemName: "timer")
        .font(.system(size: 18, weight: .semibold))
        .foregroundStyle(state.themeColor)
        .frame(width: 20, height: 20)
        .accessibilityLabel("Session running")
        .accessibilityValue(
          SessionTimerText(timer: state.timer).text
        )
    } else {
      compactTimerText(for: state)
    }
  }

  @ViewBuilder
  private func islandProgressIcon(for state: AimWidgetAttributes.ContentState, size: CGFloat)
    -> some View
  {
    if let range = state.progressRange {
      ProgressView(timerInterval: range, countsDown: true) {
        SwiftUI.EmptyView()
      } currentValueLabel: {
        activityIcon(for: state, size: size * 2 / 3)
      }
      .progressViewStyle(.circular)
      .frame(width: size, height: size)
      .tint(state.themeColor)
      .accessibilityLabel(
        "On \(state.isPauseActive ? "pause" : "break") until \(range.upperBound.formatted(date: .omitted, time: .shortened))"
      )
    } else {
      activityIcon(for: state, size: size)
    }
  }

  // Plain symbols in the theme color, matching the Lock Screen widget.
  private func symbolStatusView(_ systemName: String, size: CGFloat, tint: Color) -> some View {
    Image(systemName: systemName)
      .font(.system(size: size * 0.8, weight: .semibold))
      .foregroundStyle(tint)
      .frame(width: size, height: size)
  }

  private func expandedTimerText(
    for state: AimWidgetAttributes.ContentState
  ) -> some View {
    SessionTimerText(timer: state.timer)
      .font(.system(size: expandedTimerFontSize, weight: .semibold).width(.expanded))
      .monospacedDigit()
      .lineLimit(1)
      .minimumScaleFactor(0.76)
      .allowsTightening(true)
      .foregroundColor(state.themeColor)
      .frame(width: expandedTimerWidth, alignment: .center)
      .contentTransition(.numericText())
  }

  private func compactTimerText(for state: AimWidgetAttributes.ContentState) -> some View {
    SessionTimerText(timer: state.timer)
      .font(.system(size: compactTimerFontSize, weight: .semibold).width(.expanded))
      .monospacedDigit()
      .lineLimit(1)
      .minimumScaleFactor(0.68)
      .allowsTightening(true)
      .foregroundColor(state.themeColor)
      .frame(width: compactTimerWidth, alignment: .center)
      .contentTransition(.numericText())
  }
}

private struct AimLiveActivityContentView: View {
  @Environment(\.isActivityFullscreen) private var isFullscreen

  let attributes: AimWidgetAttributes
  let state: AimWidgetAttributes.ContentState

  var body: some View {
    Group {
      if isFullscreen {
        AimStandByActivityView(
          profileName: attributes.name, message: attributes.message, state: state
        )
      } else {
        lockScreenContent
      }
    }
    .activityBackgroundTint(isFullscreen ? .black : AimExtPalette.ink)
    .activitySystemActionForegroundColor(AimExtPalette.cream)
  }

  private var lockScreenContent: some View {
    HStack(alignment: .center, spacing: 16) {
      VStack(alignment: .leading, spacing: 8) {
        HStack(spacing: 6) {
          AimLiveActivityIcon(state: state)
            .frame(width: 18, height: 18)
            .accessibilityHidden(true)
          Text("Aim")
            .font(.system(size: 15, weight: .bold).width(.expanded))
            .foregroundColor(AimExtPalette.cream)
        }

        Text(attributes.name)
          .font(.subheadline.weight(.semibold))
          .foregroundColor(AimExtPalette.cream)

        Text(attributes.message)
          .font(.caption)
          .foregroundColor(AimExtPalette.muted)
      }

      Spacer()

      VStack(alignment: .trailing, spacing: 4) {
        if state.isPauseActive {
          statusView(
            label: "Paused",
            systemName: "pause",
            countdownRange: state.countdownRange,
            tint: state.themeColor,
            timerFont: .title,
            alignment: .trailing
          )
        } else if state.isBreakActive {
          statusView(
            label: "On a Break",
            systemName: "cup.and.saucer",
            countdownRange: state.countdownRange,
            tint: state.themeColor,
            timerFont: .title,
            alignment: .trailing
          )
        } else {
          timerText(for: state, font: .title, alignment: .trailing)
        }
      }
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 12)
  }

  private func timerText(
    for state: AimWidgetAttributes.ContentState,
    font: Font,
    alignment: TextAlignment
  ) -> some View {
    SessionTimerText(timer: state.timer)
      .font(.system(size: 30, weight: .semibold).width(.expanded))
      .monospacedDigit()
      .foregroundColor(state.themeColor)
      .multilineTextAlignment(alignment)
  }

  @ViewBuilder
  private func statusView(
    label: String,
    systemName: String,
    countdownRange: ClosedRange<Date>?,
    tint: Color,
    timerFont: Font,
    alignment: TextAlignment
  ) -> some View {
    VStack(alignment: alignment == .trailing ? .trailing : .center, spacing: 4) {
      HStack(spacing: 6) {
        AimExtGlyph(systemName: systemName, size: 24, tint: tint)
        Text(label)
          .font(.subheadline)
          .fontWeight(.semibold)
          .foregroundColor(AimExtPalette.cream)
      }

      if let countdownRange {
        Text(timerInterval: countdownRange, countsDown: true)
          .font(.system(size: 30, weight: .semibold).width(.expanded))
          .monospacedDigit()
          .foregroundColor(tint)
          .multilineTextAlignment(alignment)
      }
    }
  }
}

private struct AimStandByActivityView: View {
  let profileName: String
  let message: String
  let state: AimWidgetAttributes.ContentState

  var body: some View {
    VStack(spacing: 0) {
      timerPresentation

      VStack(spacing: 3) {
        Text(profileName)
          .font(.system(size: 15, weight: .bold))
          .lineLimit(1)
          .minimumScaleFactor(0.75)

        Text(message)
          .font(.system(size: 11))
          .foregroundStyle(AimExtPalette.muted)
          .lineLimit(1)
      }
    }
    .foregroundStyle(AimExtPalette.cream)
    .padding(.horizontal, 20)
    .padding(.vertical, 2)
    .frame(maxWidth: .infinity)
  }

  private var timerPresentation: some View {
    ZStack {
      AimExtReticleArcs()
        .stroke(
          state.themeColor.opacity(0.35),
          style: StrokeStyle(lineWidth: 116 * 84 / 744, lineCap: .round)
        )
        .frame(width: 116, height: 116)
        .accessibilityHidden(true)

      VStack(spacing: 4) {
        timer
          .font(.system(size: 48, weight: .bold).width(.expanded))
          .monospacedDigit()
          .lineLimit(1)
          .minimumScaleFactor(0.5)
          .multilineTextAlignment(.center)
          .frame(maxWidth: .infinity)

        timerDetail
          .font(.system(size: 11, weight: .medium))
          .foregroundStyle(AimExtPalette.muted)
      }
    }
    .frame(height: 120)
  }

  @ViewBuilder
  private var timer: some View {
    if let countdownRange = state.countdownRange {
      Text(timerInterval: countdownRange, countsDown: true)
    } else if state.isPauseActive || state.isBreakActive {
      Image(systemName: state.isPauseActive ? "pause.fill" : "cup.and.saucer.fill")
        .font(.system(size: 54, weight: .medium))
        .accessibilityHidden(true)
    } else {
      SessionTimerText(timer: state.timer).text
    }
  }

  @ViewBuilder
  private var timerDetail: some View {
    if state.isPauseActive || state.isBreakActive {
      HStack(spacing: 4) {
        Image(systemName: state.isPauseActive ? "pause" : "cup.and.saucer")
          .font(.system(size: 10, weight: .semibold))
          .foregroundStyle(state.themeColor)
          .accessibilityHidden(true)
        Text(state.isPauseActive ? "Paused" : "On a Break")
      }
    } else if let endTime = state.expectedEndTime {
      Text("Done at \(endTime, style: .time)")
    }
  }
}

/// The reticle in the theme color for the default icon; an alternate app icon the user picked
/// keeps its own artwork.
private struct AimLiveActivityIcon: View {
  let state: AimWidgetAttributes.ContentState

  var body: some View {
    if state.appIcon == .defaultIcon {
      AimExtReticleMark(color: state.themeColor)
    } else {
      Image(state.appIcon.liveActivityAssetName)
        .resizable()
        .scaledToFit()
    }
  }
}

// MARK: - Extension design

// Widget and Live Activity targets can't see the app's AimDesign.swift, so they keep a copy of
// the palette and the reticle here. This file also compiles into the app, hence the distinct names.
enum AimExtPalette {
  static let ink = adaptive(dark: 0x14110F, light: 0xFBF6EF)
  static let inkRaised = adaptive(dark: 0x1D1916, light: 0xFFFFFF)
  static let hairline = Color(uiColor: UIColor {
    $0.userInterfaceStyle == .dark
      ? UIColor.white.withAlphaComponent(0.08) : UIColor.black.withAlphaComponent(0.08)
  })
  static let cream = adaptive(dark: 0xFBF6EF, light: 0x14110F)
  static let muted = cream.opacity(0.56)
  static let faint = cream.opacity(0.28)
  static let onAccent = Color(red: 0x14 / 255, green: 0x11 / 255, blue: 0x0F / 255)

  private static func adaptive(dark: Int, light: Int) -> Color {
    func ui(_ v: Int) -> UIColor {
      UIColor(
        red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
        blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }
    return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? ui(dark) : ui(light) })
  }
}

/// Four arcs with gaps on the axes: radius 330, stroke 84, gap 120 in a 744 box.
struct AimExtReticleArcs: Shape {
  func path(in rect: CGRect) -> Path {
    let r = min(rect.width, rect.height) / 2 * (330.0 / 372.0)
    let center = CGPoint(x: rect.midX, y: rect.midY)
    let halfGap = (120.0 / 330.0) / 2
    let sweep = .pi / 2 - 2 * halfGap
    var path = Path()
    for q in 0..<4 {
      let start = Double(q) * .pi / 2 + halfGap - .pi / 2
      path.move(to: CGPoint(x: center.x + r * cos(start), y: center.y + r * sin(start)))
      path.addRelativeArc(
        center: center, radius: r, startAngle: .radians(start), delta: .radians(sweep))
    }
    return path
  }
}

struct AimExtReticleMark: View {
  var color: Color

  var body: some View {
    GeometryReader { geo in
      let side = min(geo.size.width, geo.size.height)
      ZStack {
        AimExtReticleArcs()
          .stroke(color, style: StrokeStyle(lineWidth: side * 84 / 744, lineCap: .round))
        Circle()
          .fill(color)
          .frame(width: side * 240 / 744, height: side * 240 / 744)
      }
      .frame(width: side, height: side)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .aspectRatio(1, contentMode: .fit)
  }
}

/// Ring badge with an SF Symbol, the extension twin of the app's AimGlyph.
struct AimExtGlyph: View {
  let systemName: String
  var size: CGFloat = 28
  var tint: Color

  var body: some View {
    ZStack {
      Circle().fill(tint.opacity(0.14))
      Circle().strokeBorder(tint.opacity(0.45), lineWidth: 1)
      Image(systemName: systemName)
        .font(.system(size: size * 0.42, weight: .semibold))
        .foregroundStyle(tint)
    }
    .frame(width: size, height: size)
    .accessibilityHidden(true)
  }
}

// The width environment value requires the iOS 27 SDK bundled with Xcode 27 / Swift 6.4.
#if compiler(>=6.4)
  @available(iOS 27.0, *)
  private struct WidthAwareCompactIslandContent<Content: View>: View {
    @Environment(\.isDynamicIslandLimitedInWidth) private var isWidthLimited
    @ViewBuilder let content: (Bool) -> Content

    var body: some View {
      content(isWidthLimited)
    }
  }
#endif

extension AimWidgetAttributes {
  fileprivate static var preview: AimWidgetAttributes {
    AimWidgetAttributes(
      name: "Deep Work",
      message: "Keep your aim on the work in front of you")
  }
}

extension AimWidgetAttributes.ContentState {
  fileprivate static var elapsed: AimWidgetAttributes.ContentState {
    AimWidgetAttributes.ContentState(startTime: .now.addingTimeInterval(-15 * 60))
  }

  fileprivate static var expired: AimWidgetAttributes.ContentState {
    AimWidgetAttributes.ContentState(
      startTime: .now.addingTimeInterval(-61 * 60), expectedEndTime: .now.addingTimeInterval(-60))
  }

  fileprivate static var mintCat: AimWidgetAttributes.ContentState {
    var state = shortTime
    state.themeColorName = "Mint Fresh"
    state.appIconName = AppIconOption.mono.alternateIconName
    return state
  }

  fileprivate static var shortTime: AimWidgetAttributes.ContentState {
    AimWidgetAttributes
      .ContentState(
        startTime: Date(timeIntervalSinceNow: -60),
        expectedEndTime: Date(timeIntervalSinceNow: 25 * 60),
        isBreakActive: false,
        breakStartTime: nil,
        breakEndTime: nil,
        usedBreakDurationInSeconds: 0,
        isPauseActive: false,
        pauseStartTime: nil,
        pauseEndTime: nil
      )
  }

  fileprivate static var longTime: AimWidgetAttributes.ContentState {
    AimWidgetAttributes.ContentState(
      startTime: Date(timeIntervalSinceNow: -60),
      expectedEndTime: Date(timeIntervalSinceNow: 2 * 60 * 60),
      isBreakActive: false,
      breakStartTime: nil,
      breakEndTime: nil,
      usedBreakDurationInSeconds: 0,
      isPauseActive: false,
      pauseStartTime: nil,
      pauseEndTime: nil
    )
  }

  fileprivate static var breakActive: AimWidgetAttributes.ContentState {
    AimWidgetAttributes.ContentState(
      startTime: Date(timeIntervalSinceNow: -60),
      expectedEndTime: Date(timeIntervalSinceNow: 5 * 60),
      isBreakActive: true,
      breakStartTime: Date.now,
      breakEndTime: nil,
      usedBreakDurationInSeconds: 0,
      isPauseActive: false,
      pauseStartTime: nil,
      pauseEndTime: nil
    )
  }

  fileprivate static var pauseActive: AimWidgetAttributes.ContentState {
    AimWidgetAttributes.ContentState(
      startTime: Date(timeIntervalSinceNow: -60),
      expectedEndTime: Date(timeIntervalSinceNow: 10 * 60),
      isBreakActive: false,
      breakStartTime: nil,
      breakEndTime: nil,
      usedBreakDurationInSeconds: 0,
      isPauseActive: true,
      pauseStartTime: Date.now,
      pauseEndTime: nil
    )
  }
}

@available(iOS 18.0, *)
#Preview("Notification", as: .content, using: AimWidgetAttributes.preview) {
  AimWidgetLiveActivity()
} contentStates: {
  AimWidgetAttributes.ContentState.mintCat
  AimWidgetAttributes.ContentState.shortTime
  AimWidgetAttributes.ContentState.longTime
  AimWidgetAttributes.ContentState.breakActive
  AimWidgetAttributes.ContentState.pauseActive
}

@available(iOS 18.0, *)
#Preview("Island · Compact", as: .dynamicIsland(.compact), using: AimWidgetAttributes.preview) {
  AimWidgetLiveActivity()
} contentStates: {
  AimWidgetAttributes.ContentState.mintCat
  AimWidgetAttributes.ContentState.elapsed
  AimWidgetAttributes.ContentState.expired
  AimWidgetAttributes.ContentState.breakActive
  AimWidgetAttributes.ContentState.pauseActive
}

@available(iOS 18.0, *)
#Preview("Island · Minimal", as: .dynamicIsland(.minimal), using: AimWidgetAttributes.preview) {
  AimWidgetLiveActivity()
} contentStates: {
  AimWidgetAttributes.ContentState.shortTime
  AimWidgetAttributes.ContentState.breakActive
  AimWidgetAttributes.ContentState.pauseActive
}

#Preview("Nightstand · Session", traits: .fixedLayout(width: 390, height: 180)) {
  AimStandByActivityView(
    profileName: "💪 Work",
    message: AimWidgetAttributes.preview.message,
    state: AimWidgetAttributes.ContentState.mintCat
  )
  .background(AimExtPalette.ink)
}

#Preview("Nightstand · Long name", traits: .fixedLayout(width: 320, height: 180)) {
  AimStandByActivityView(
    profileName: "A very long profile name that should truncate cleanly",
    message: AimWidgetAttributes.preview.message,
    state: AimWidgetAttributes.ContentState.longTime
  )
  .background(AimExtPalette.ink)
}

#Preview("Nightstand · On break", traits: .fixedLayout(width: 390, height: 180)) {
  AimStandByActivityView(
    profileName: "💪 Work",
    message: AimWidgetAttributes.preview.message,
    state: AimWidgetAttributes.ContentState.breakActive
  )
  .background(AimExtPalette.ink)
}

#Preview("Nightstand · On pause", traits: .fixedLayout(width: 390, height: 180)) {
  AimStandByActivityView(
    profileName: "💪 Work",
    message: AimWidgetAttributes.preview.message,
    state: AimWidgetAttributes.ContentState.pauseActive
  )
  .background(AimExtPalette.ink)
}

#Preview("Nightstand · Count up", traits: .fixedLayout(width: 320, height: 180)) {
  AimStandByActivityView(
    profileName: "Reading",
    message: AimWidgetAttributes.preview.message,
    state: AimWidgetAttributes.ContentState(startTime: Date(timeIntervalSinceNow: -7_800))
  )
  .background(AimExtPalette.ink)
}

#Preview("Nightstand · Pause, no end", traits: .fixedLayout(width: 320, height: 180)) {
  AimStandByActivityView(
    profileName: "Reading",
    message: AimWidgetAttributes.preview.message,
    state: AimWidgetAttributes.ContentState(
      startTime: Date(timeIntervalSinceNow: -7_800), isPauseActive: true
    )
  )
  .background(AimExtPalette.ink)
}

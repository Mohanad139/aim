import Combine
import FamilyControls
import SwiftUI
import UIKit

struct ActiveProfileSessionView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @EnvironmentObject private var strategyManager: StrategyManager
  @EnvironmentObject private var themeManager: ThemeManager

  let profile: BlockedProfiles
  let elapsedTime: TimeInterval
  let displayTime: TimeInterval
  let isBreakAvailable: Bool
  let isBreakActive: Bool
  let isPauseActive: Bool
  let isCountdownExpired: Bool
  let onBreakTapped: () -> Void
  let onStopTapped: () -> Void
  let onExpiredCountdownReset: () -> Void

  @State private var showEmergencyView = false
  @State private var showingAlert = false
  @State private var alertMessage = ""
  @State private var focusMessageIndex = Self.initialFocusMessageIndex()

  private let focusMessageTimer = Timer.publish(every: 10, on: .main, in: .common).autoconnect()

  private var showStopButton: Bool {
    profile.showStopButton(elapsedTime: elapsedTime) && !isHardModeActionLocked
  }

  private var stopButtonAction: BlockingStrategySessionAction {
    blockingStrategy?.activeSessionAction(isPauseActive: isPauseActive) ?? .stop()
  }

  private var activeSession: BlockedProfileSession? {
    guard let session = strategyManager.activeSession,
      session.blockedProfile.id == profile.id
    else { return nil }
    return session
  }

  private var isHardModeActionLocked: Bool {
    activeSession?.isSessionActionLockedByHardMode() ?? false
  }

  private var breakButtonTitle: String {
    "Hold to " + (isBreakActive ? "Stop Break" : "Start Break")
  }

  private var focusMessage: String {
    guard FocusMessages.messages.indices.contains(focusMessageIndex) else {
      return FocusMessages.getRandomMessage()
    }
    return FocusMessages.messages[focusMessageIndex]
  }

  private var strategyName: String {
    guard let strategyId = profile.blockingStrategyId else {
      return "No Strategy"
    }
    return StrategyManager.getStrategyFromId(id: strategyId).name
  }

  private var blockingStrategy: BlockingStrategy? {
    guard let strategyId = profile.blockingStrategyId else {
      return nil
    }
    return StrategyManager.getStrategyFromId(id: strategyId)
  }

  private var isSoftUnblockStrategy: Bool {
    guard let strategyId = profile.blockingStrategyId else { return false }
    return [
      NFCSoftUnblockBlockingStrategy.id,
      QRSoftUnblockBlockingStrategy.id,
    ].contains(strategyId)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      topControls

      GeometryReader { geometry in
        ScrollView {
          VStack(spacing: 0) {
            Spacer(minLength: 12)
            reticle
            Spacer(minLength: 20)
            VStack(spacing: 22) {
              profileDetails
              actionSection
            }
          }
          .frame(minHeight: max(0, geometry.size.height - 16))
          .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
      }
    }
    .padding(.horizontal, 20)
    .padding(.top, 8)
    .aimBackground()
    .sheet(isPresented: $showEmergencyView) {
      EmergencyView()
        .presentationDetents(
          dynamicTypeSize.isAccessibilitySize ? [.large] : [.height(300), .large]
        )
        .presentationDragIndicator(.visible)
        .presentationBackground(AimPalette.ink)
    }
    .sheet(isPresented: $strategyManager.showCustomStrategyView) {
      BlockingStrategyActionView(
        customView: strategyManager.customStrategyView,
        presentationDetents: strategyManager.customStrategyViewPresentationDetents
      )
    }
    .onReceive(focusMessageTimer) { _ in
      rotateFocusMessage()
    }
    .onReceive(strategyManager.$errorMessage) { errorMessage in
      guard let message = errorMessage else { return }
      alertMessage = message
      showingAlert = true
    }
    .alert("Whoops", isPresented: $showingAlert) {
      Button("OK", role: .cancel) {
        dismissAlert()
      }
    } message: {
      Text(alertMessage)
    }
  }

  private var topControls: some View {
    HStack {
      AimIconButton(systemName: "xmark", accessibilityLabel: "Close") { dismiss() }
      Spacer()
      AimEyebrow("Locked in")
      Spacer()
      // Balances the close button so the eyebrow stays centred.
      Color.clear.frame(width: 40, height: 40)
    }
  }

  private var statusMessage: String? {
    if isPauseActive {
      return "Paused"
    }
    if isBreakActive {
      return "On a Break"
    }
    return nil
  }

  private var statusIconName: String? {
    if isPauseActive {
      return "pause.fill"
    }
    if isBreakActive {
      return "cup.and.saucer.fill"
    }
    return nil
  }

  private var timer: some View {
    Text(DateFormatters.formatDurationClock(displayTime))
      .font(.aimDisplay(46, weight: .semibold))
      .monospacedDigit()
      .foregroundStyle(AimPalette.cream)
      .lineLimit(1)
      .minimumScaleFactor(0.5)
      .contentTransition(.numericText())
      .animation(.default, value: displayTime)
      .accessibilityLabel("Time in session")
      .accessibilityValue(DateFormatters.formatDurationClock(displayTime))
  }

  private var scheduledEndTime: Date? {
    guard let session = strategyManager.activeSession,
      session.blockedProfile.id == profile.id
    else { return nil }

    return SessionTimeCalculator.scheduledEndTime(for: session)
  }

  /// How far through a scheduled session we are, or nil when the session has no end.
  private var scheduledProgress: Double? {
    guard let session = activeSession, let end = scheduledEndTime else { return nil }
    let total = end.timeIntervalSince(session.startTime)
    guard total > 0 else { return nil }
    return min(1, max(0, Date().timeIntervalSince(session.startTime) / total))
  }

  private var isHolding: Bool { isPauseActive || isBreakActive }

  private var reticle: some View {
    let accent = themeManager.themeColor
    let progress = scheduledProgress
    return ZStack {
      Circle()
        .fill(
          RadialGradient(
            colors: [accent.opacity(isHolding ? 0.1 : 0.24), .clear],
            center: .center, startRadius: 10, endRadius: 190)
        )

      // Track, then the lit arcs (progress for scheduled sessions, full and turning otherwise).
      ReticleArcs()
        .stroke(AimPalette.inkHigh, style: StrokeStyle(lineWidth: 16, lineCap: .round))
        .padding(20)

      ReticleArcs(fill: progress ?? 1)
        .stroke(
          isHolding ? accent.opacity(0.45) : accent,
          style: StrokeStyle(lineWidth: 16, lineCap: .round)
        )
        .padding(20)
        .aimSlowSpin(progress == nil && !isHolding)
        .animation(.easeInOut(duration: 0.6), value: progress)

      Circle()
        .strokeBorder(AimPalette.hairline, lineWidth: 1)
        .padding(60)

      VStack(spacing: 8) {
        if let statusMessage, let statusIconName {
          Label(statusMessage, systemImage: statusIconName)
            .font(.aimEyebrow)
            .tracking(1.2)
            .textCase(.uppercase)
            .foregroundStyle(accent)
        }

        timer

        if let scheduledEndTime {
          Text("Runs until \(scheduledEndTime, style: .time)")
            .font(.footnote)
            .foregroundStyle(AimPalette.muted)
        }
      }
      .padding(.horizontal, 74)
    }
    .frame(width: 310, height: 310)
    .frame(maxWidth: .infinity)
  }

  private var profileDetails: some View {
    VStack(spacing: 10) {
      Text(profile.name)
        .font(.aimDisplay(24))
        .foregroundStyle(AimPalette.cream)
        .multilineTextAlignment(.center)
        .lineLimit(2)

      HStack(spacing: 8) {
        AimGlyph(
          systemName: SessionStrategySymbol.name(for: profile.blockingStrategyId),
          size: 24)

        Text(strategyName)
          .font(.subheadline)
          .fontWeight(.semibold)
          .foregroundStyle(AimPalette.muted)
      }

      Text(focusMessage)
        .font(.subheadline)
        .foregroundStyle(AimPalette.muted)
        .multilineTextAlignment(.center)
        .lineLimit(2)
        .contentTransition(.opacity)
        .animation(.easeInOut(duration: 0.35), value: focusMessage)
        .padding(.horizontal, 12)

      if isSoftUnblockStrategy {
        SoftUnblockActiveGrantsCard(profileId: profile.id)
          .padding(.top, 4)
      }
    }
    .frame(maxWidth: .infinity)
  }

  private var actionSection: some View {
    VStack(spacing: 12) {
      if isCountdownExpired && (activeSession?.canResetExpiredCountdown() ?? true) {
        VStack(spacing: 14) {
          Text("Time is up, but your session is still running.")
            .font(.footnote)
            .fontWeight(.semibold)
            .foregroundStyle(AimPalette.muted)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)

          ActiveSessionActionButton(
            title: "Start Over",
            iconName: "arrow.counterclockwise",
            role: .destructive,
            action: onExpiredCountdownReset
          )
        }
      } else {
        HStack(alignment: .top, spacing: 18) {
          if !isPauseActive && isBreakAvailable {
            ActiveSessionActionButton(
              title: breakButtonTitle,
              iconName: isBreakActive ? "cup.and.saucer.fill" : "cup.and.saucer",
              role: isBreakActive ? .active : .standard,
              requiresLongPress: true,
              action: onBreakTapped
            )
          }

          if profile.enableEmergencyUnblock {
            ActiveSessionActionButton(
              title: "Emergency",
              iconName: "light.beacon.max",
              role: .destructive,
              action: {
                showEmergencyView = true
              }
            )
          }

          if showStopButton {
            ActiveSessionActionButton(
              title: stopButtonAction.title,
              iconName: stopButtonAction.systemImageName,
              role: .primary,
              action: onStopTapped
            )
          }
        }
        .frame(maxWidth: .infinity)

        if let session = activeSession, session.isStopLockedByHardMode(),
          let unlockTime = session.hardModeUnlockTime
        {
          Label(
            "You can stop at \(unlockTime.formatted(date: .omitted, time: .shortened))",
            systemImage: "lock"
          )
          .font(.caption)
          .foregroundStyle(AimPalette.muted)
          .multilineTextAlignment(.center)
          .fixedSize(horizontal: false, vertical: true)
        }
      }
    }
  }

  private func rotateFocusMessage() {
    guard !FocusMessages.messages.isEmpty else { return }
    withAnimation(.easeInOut(duration: 0.35)) {
      focusMessageIndex = (focusMessageIndex + 1) % FocusMessages.messages.count
    }
  }

  private func dismissAlert() {
    showingAlert = false
    strategyManager.errorMessage = nil
  }

  private static func initialFocusMessageIndex() -> Int {
    guard !FocusMessages.messages.isEmpty else { return 0 }
    return Int.random(in: 0..<FocusMessages.messages.count)
  }
}

// MARK: - Shared session helpers

/// SF Symbol for a blocking strategy, used in place of the old strategy sticker art.
enum SessionStrategySymbol {
  static func name(for strategyId: String?) -> String {
    switch strategyId {
    case "ManualBlockingStrategy": return "hand.tap"
    case "NFCBlockingStrategy", "NFCManualBlockingStrategy": return "wave.3.right"
    case "NFCPauseTimerBlockingStrategy", "QRPauseTimerBlockingStrategy": return "pause"
    case "NFCSoftUnblockBlockingStrategy", "QRSoftUnblockBlockingStrategy":
      return "lock.open"
    case "NFCTimerBlockingStrategy", "QRTimerBlockingStrategy", "ShortcutTimerBlockingStrategy":
      return "timer"
    case "QRCodeBlockingStrategy", "QRManualBlockingStrategy": return "qrcode"
    default: return "shield.lefthalf.filled"
    }
  }
}

/// Aim primary button: solid accent, ink label, 52pt, no shimmer.
struct SessionPrimaryButton: View {
  @EnvironmentObject private var themeManager: ThemeManager

  let title: String
  var systemImage: String? = nil
  var tint: Color? = nil
  var isLoading = false
  var isDisabled = false
  var accessibilityLabel: String? = nil
  var haptic = true
  let action: () -> Void

  var body: some View {
    let color = tint ?? themeManager.themeColor
    Button {
      guard !isLoading, !isDisabled else { return }
      if haptic { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
      action()
    } label: {
      HStack(spacing: 8) {
        if isLoading {
          ProgressView().tint(AimPalette.onAccent)
        } else {
          if let systemImage {
            Image(systemName: systemImage)
              .font(.system(size: 16, weight: .bold))
          }
          Text(title)
            .font(.headline)
        }
      }
      .foregroundStyle(AimPalette.onAccent)
      .frame(maxWidth: .infinity)
      .frame(height: 52)
      .background(color, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
      .opacity(isDisabled || isLoading ? 0.45 : 1)
      .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
    .buttonStyle(SessionPressStyle())
    .disabled(isDisabled || isLoading)
    .modifier(OptionalAccessibilityLabel(label: accessibilityLabel))
  }
}

private struct OptionalAccessibilityLabel: ViewModifier {
  let label: String?

  func body(content: Content) -> some View {
    if let label {
      content.accessibilityLabel(label)
    } else {
      content
    }
  }
}

struct SessionPressStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed ? 0.96 : 1)
      .animation(
        .spring(response: 0.22, dampingFraction: 0.72),
        value: configuration.isPressed
      )
  }
}

private enum SoftUnblockActiveGrantResource {
  case stored(SoftUnblockResource)
  case preview(title: String, systemImageName: String)
}

private struct SoftUnblockActiveGrantDisplay: Identifiable {
  let id: UUID
  let resource: SoftUnblockActiveGrantResource
  let createdAt: Date
  let expiresAt: Date

  init(grant: SoftUnblockGrant) {
    id = grant.id
    resource = .stored(grant.resource)
    createdAt = grant.createdAt
    expiresAt = grant.expiresAt
  }

  init(
    id: UUID,
    title: String,
    systemImageName: String,
    createdAt: Date,
    expiresAt: Date
  ) {
    self.id = id
    resource = .preview(title: title, systemImageName: systemImageName)
    self.createdAt = createdAt
    self.expiresAt = expiresAt
  }
}

private enum SoftUnblockActiveGrantsSource {
  case live
  case preview([SoftUnblockActiveGrantDisplay])

  func activeGrants(for profileId: UUID, at date: Date) -> [SoftUnblockActiveGrantDisplay] {
    switch self {
    case .live:
      return SoftUnblockGrantStore.activeGrants(for: profileId, at: date).map {
        SoftUnblockActiveGrantDisplay(grant: $0)
      }
    case .preview(let grants):
      return grants.filter { $0.expiresAt > date }
    }
  }
}

private struct SoftUnblockActiveGrantsSourceKey: EnvironmentKey {
  static let defaultValue = SoftUnblockActiveGrantsSource.live
}

extension EnvironmentValues {
  fileprivate var softUnblockActiveGrantsSource: SoftUnblockActiveGrantsSource {
    get { self[SoftUnblockActiveGrantsSourceKey.self] }
    set { self[SoftUnblockActiveGrantsSourceKey.self] = newValue }
  }
}

private struct SoftUnblockActiveGrantsCard: View {
  private static let visibleGrantLimit = 3

  @Environment(\.softUnblockActiveGrantsSource) private var activeGrantsSource

  let profileId: UUID

  var body: some View {
    TimelineView(.periodic(from: .now, by: 1)) { timeline in
      let activeGrants = activeGrantsSource.activeGrants(for: profileId, at: timeline.date)
        .sorted { lhs, rhs in
          if lhs.expiresAt == rhs.expiresAt {
            return lhs.createdAt < rhs.createdAt
          }
          return lhs.expiresAt < rhs.expiresAt
        }
      let visibleGrants = Array(activeGrants.prefix(Self.visibleGrantLimit))
      let overflowCount = activeGrants.count - visibleGrants.count

      if !activeGrants.isEmpty {
        VStack(spacing: 4) {
          AimEyebrow("Temporary access")
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, 2)
          ForEach(visibleGrants) { grant in
            SoftUnblockActiveGrantRow(
              grant: grant,
              date: timeline.date
            )
          }

          if overflowCount > 0 {
            Text("+\(overflowCount) others running")
              .font(.caption)
              .fontWeight(.medium)
              .foregroundStyle(AimPalette.muted)
              .frame(maxWidth: .infinity, alignment: .leading)
              .padding(.top, 4)
          }
        }
        .aimCard(padding: 14, radius: 18)
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .animation(.easeInOut(duration: 0.25), value: activeGrants.map(\.id))
      }
    }
  }
}

private struct SoftUnblockActiveGrantRow: View {
  @EnvironmentObject private var themeManager: ThemeManager
  private var themeColor: Color { themeManager.themeColor }

  let grant: SoftUnblockActiveGrantDisplay
  let date: Date

  private var remainingSeconds: Int {
    max(Int(ceil(grant.expiresAt.timeIntervalSince(date))), 0)
  }

  private var countdownText: String {
    String(
      format: "%02d:%02d",
      remainingSeconds / 60,
      remainingSeconds % 60
    )
  }

  private var accessibilityCountdownText: String {
    let minutes = remainingSeconds / 60
    let seconds = remainingSeconds % 60
    let minuteLabel = minutes == 1 ? "minute" : "minutes"
    let secondLabel = seconds == 1 ? "second" : "seconds"
    return "\(minutes) \(minuteLabel) and \(seconds) \(secondLabel) to go"
  }

  var body: some View {
    HStack(spacing: 10) {
      resourceLabel
        .font(.subheadline)
        .fontWeight(.medium)
        .foregroundStyle(AimPalette.cream)
        .lineLimit(1)
        .minimumScaleFactor(0.8)

      Spacer(minLength: 8)

      Text(countdownText)
        .font(.aimDisplay(15, weight: .semibold))
        .monospacedDigit()
        .foregroundStyle(themeColor)
        .contentTransition(.numericText(countsDown: true))
        .accessibilityLabel(accessibilityCountdownText)
    }
    .padding(.vertical, 6)
  }

  @ViewBuilder
  private var resourceLabel: some View {
    switch grant.resource {
    case .stored(.application(let token)):
      Label(token)
    case .stored(.category(let token)):
      Label(token)
    case .preview(let title, let systemImageName):
      Label(title, systemImage: systemImageName)
    }
  }
}

private enum ActiveSessionActionRole {
  case standard
  case active
  case primary
  case destructive
}

/// Round AimGlyph-style control with its title underneath, laid out in a row under the reticle.
private struct ActiveSessionActionButton: View {
  @EnvironmentObject private var themeManager: ThemeManager

  let title: String
  let iconName: String
  let role: ActiveSessionActionRole
  var requiresLongPress = false
  let action: () -> Void

  @State private var isPressed = false

  private var tint: Color {
    role == .destructive ? .red : themeManager.themeColor
  }

  private var isFilled: Bool {
    role == .primary || role == .active
  }

  var body: some View {
    Group {
      if requiresLongPress {
        label
          .scaleEffect(isPressed ? 0.92 : 1)
          .animation(.spring(response: 0.22, dampingFraction: 0.72), value: isPressed)
          .onLongPressGesture(
            minimumDuration: 0.8,
            pressing: { pressing in
              isPressed = pressing
            },
            perform: triggerAction
          )
          .accessibilityElement(children: .combine)
          .accessibilityAddTraits(.isButton)
      } else {
        Button(action: triggerAction) {
          label
        }
        .buttonStyle(SessionPressStyle())
      }
    }
  }

  private var label: some View {
    VStack(spacing: 10) {
      ZStack {
        AimGlyph(systemName: iconName, size: 68, tint: tint, filled: isFilled)
        if requiresLongPress {
          Circle()
            .trim(from: 0, to: isPressed ? 1 : 0)
            .stroke(tint, style: StrokeStyle(lineWidth: 3, lineCap: .round))
            .rotationEffect(.degrees(-90))
            .frame(width: 78, height: 78)
            .animation(isPressed ? .linear(duration: 0.8) : .easeOut(duration: 0.2), value: isPressed)
        }
      }
      .frame(width: 80, height: 80)

      Text(title)
        .font(.footnote.weight(.semibold))
        .foregroundStyle(role == .destructive ? Color.red : AimPalette.cream)
        .multilineTextAlignment(.center)
        .lineLimit(2)
        .minimumScaleFactor(0.8)
        .frame(width: 96)
    }
    .contentShape(Rectangle())
  }

  private func triggerAction() {
    UIImpactFeedbackGenerator(style: .light).impactOccurred()
    action()
  }
}

#Preview("Default session") {
  ActiveProfileSessionView(
    profile: BlockedProfiles(name: "Work Focus"),
    elapsedTime: 3665,
    displayTime: 3665,
    isBreakAvailable: true,
    isBreakActive: false,
    isPauseActive: false,
    isCountdownExpired: false,
    onBreakTapped: {},
    onStopTapped: {},
    onExpiredCountdownReset: {}
  )
  .environmentObject(StrategyManager())
  .environmentObject(ThemeManager())
}

#Preview("Temporary Access, single app") {
  let previewDate = Date()
  let profile = BlockedProfiles(
    id: UUID(uuidString: "8C58F66A-1F6E-45D7-97CC-95756AB663C2")!,
    name: "Deep Work",
    blockingStrategyId: NFCSoftUnblockBlockingStrategy.id,
    enableBreaks: false
  )

  ActiveProfileSessionView(
    profile: profile,
    elapsedTime: 733,
    displayTime: 733,
    isBreakAvailable: false,
    isBreakActive: false,
    isPauseActive: false,
    isCountdownExpired: false,
    onBreakTapped: {},
    onStopTapped: {},
    onExpiredCountdownReset: {}
  )
  .environment(
    \.softUnblockActiveGrantsSource,
    .preview([
      SoftUnblockActiveGrantDisplay(
        id: UUID(uuidString: "B0C1B326-E87C-4692-BE1E-04AEEDC04880")!,
        title: "Instagram",
        systemImageName: "camera.fill",
        createdAt: previewDate.addingTimeInterval(-38),
        expiresAt: previewDate.addingTimeInterval(262)
      )
    ])
  )
  .environmentObject(StrategyManager())
  .environmentObject(ThemeManager())
}

#Preview("Temporary Access, several apps") {
  let previewDate = Date()
  let profile = BlockedProfiles(
    id: UUID(uuidString: "31C8D175-A37C-4C82-919E-6BB06E9C9B6B")!,
    name: "Deep Study",
    blockingStrategyId: QRSoftUnblockBlockingStrategy.id,
    enableBreaks: false
  )

  ActiveProfileSessionView(
    profile: profile,
    elapsedTime: 1_254,
    displayTime: 1_254,
    isBreakAvailable: false,
    isBreakActive: false,
    isPauseActive: false,
    isCountdownExpired: false,
    onBreakTapped: {},
    onStopTapped: {},
    onExpiredCountdownReset: {}
  )
  .environment(
    \.softUnblockActiveGrantsSource,
    .preview([
      SoftUnblockActiveGrantDisplay(
        id: UUID(uuidString: "B00A56CF-F936-4B5C-875C-77943D503961")!,
        title: "Instagram",
        systemImageName: "camera.fill",
        createdAt: previewDate.addingTimeInterval(-61),
        expiresAt: previewDate.addingTimeInterval(119)
      ),
      SoftUnblockActiveGrantDisplay(
        id: UUID(uuidString: "7921AAAF-DCC0-41CC-82BC-8E5291C53B65")!,
        title: "Social",
        systemImageName: "person.2.fill",
        createdAt: previewDate.addingTimeInterval(-28),
        expiresAt: previewDate.addingTimeInterval(212)
      ),
      SoftUnblockActiveGrantDisplay(
        id: UUID(uuidString: "A792D79C-E42C-498F-9DEE-CA417F13D398")!,
        title: "YouTube",
        systemImageName: "play.rectangle.fill",
        createdAt: previewDate.addingTimeInterval(-23),
        expiresAt: previewDate.addingTimeInterval(397)
      ),
      SoftUnblockActiveGrantDisplay(
        id: UUID(uuidString: "41764C6B-1592-4A15-BB7E-8F5CB827B4BC")!,
        title: "Entertainment",
        systemImageName: "film.fill",
        createdAt: previewDate.addingTimeInterval(-10),
        expiresAt: previewDate.addingTimeInterval(530)
      ),
    ])
  )
  .environmentObject(StrategyManager())
  .environmentObject(ThemeManager())
  .preferredColorScheme(.dark)
}

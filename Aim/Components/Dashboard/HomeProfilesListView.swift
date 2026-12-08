import SwiftUI

struct HomeProfilesListView: View {
  let profiles: [BlockedProfiles]
  let isBlocking: Bool
  let activeSessionProfileId: UUID?
  let elapsedTime: TimeInterval
  let isPauseActive: Bool
  var isHardModeActionLocked: Bool = false
  let onManageTapped: () -> Void
  let onStartTapped: (BlockedProfiles) -> Void
  let onStopTapped: (BlockedProfiles) -> Void
  let onEditTapped: (BlockedProfiles) -> Void
  let onStatsTapped: (BlockedProfiles) -> Void
  var selectedProfileId: UUID? = nil
  var onSelectProfile: ((BlockedProfiles) -> Void)? = nil

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        AimEyebrow("Profiles")
        Spacer()
        Button("Manage", action: onManageTapped)
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(AimPalette.cream)
          .padding(.horizontal, 14)
          .padding(.vertical, 7)
          .background(AimPalette.inkRaised, in: Capsule())
          .overlay(Capsule().strokeBorder(AimPalette.hairline, lineWidth: 1))
          .buttonStyle(.plain)
      }
      .padding(.bottom, 4)

      VStack(spacing: 0) {
        ForEach(Array(profiles.enumerated()), id: \.element.id) { index, profile in
          HomeProfileRow(
            profile: profile,
            isBlocking: isBlocking,
            isActive: profile.id == activeSessionProfileId,
            elapsedTime: elapsedTime,
            isPauseActive: isPauseActive,
            isHardModeActionLocked: isHardModeActionLocked,
            isSelected: profile.id == selectedProfileId,
            selectsInsights: onSelectProfile != nil,
            onSelected: {
              onSelectProfile?(profile)
            },
            onStartTapped: {
              onStartTapped(profile)
            },
            onStopTapped: {
              onStopTapped(profile)
            },
            onEditTapped: {
              onEditTapped(profile)
            },
            onStatsTapped: {
              onStatsTapped(profile)
            }
          )

          if index < profiles.count - 1 {
            Rectangle()
              .fill(AimPalette.hairline)
              .frame(height: 1)
              .padding(.leading, 16)
          }
        }
      }
      .background(
        AimPalette.inkRaised,
        in: RoundedRectangle(cornerRadius: 22, style: .continuous)
      )
      .overlay(
        RoundedRectangle(cornerRadius: 22, style: .continuous)
          .strokeBorder(AimPalette.hairline, lineWidth: 1)
      )
    }
  }
}

private struct HomeProfileRow: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @EnvironmentObject private var themeManager: ThemeManager
  @State private var hasRoomForMiniChart = false

  let profile: BlockedProfiles
  let isBlocking: Bool
  let isActive: Bool
  let elapsedTime: TimeInterval
  let isPauseActive: Bool
  let isHardModeActionLocked: Bool
  let isSelected: Bool
  let selectsInsights: Bool
  let onSelected: () -> Void
  let onStartTapped: () -> Void
  let onStopTapped: () -> Void
  let onEditTapped: () -> Void
  let onStatsTapped: () -> Void

  private var showsMiniChart: Bool {
    hasRoomForMiniChart && !dynamicTypeSize.isAccessibilitySize
  }

  private var canStart: Bool {
    !isBlocking
  }

  private var canStop: Bool {
    profile.showStopButton(elapsedTime: elapsedTime) && !isHardModeActionLocked
  }

  private var blockingStrategy: BlockingStrategy? {
    guard let strategyId = profile.blockingStrategyId else { return nil }
    return StrategyManager.getStrategyFromId(id: strategyId)
  }

  private var activeAction: BlockingStrategySessionAction {
    blockingStrategy?.activeSessionAction(
      isPauseActive: isPauseActive,
      isEnabled: canStop
    ) ?? .stop(isEnabled: canStop)
  }

  var body: some View {
    HStack(spacing: 12) {
      Button(action: selectsInsights ? onSelected : onEditTapped) {
        ProfileSummaryContent(
          profile: profile,
          isActive: false,
          metadata: .appsAndDomains,
          showsStatusLine: true,
          layout: .dashboard,
          statusMode: .scheduleOnly
        )
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityLabel(
        selectsInsights ? "See insights for \(profile.name)" : "Edit profile \(profile.name)"
      )
      .accessibilityAddTraits(isSelected ? [.isSelected] : [])

      if showsMiniChart {
        Button(action: onStatsTapped) {
          ProfileUsageMiniBarChart(profile: profile)
            .frame(width: 118, height: 62)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("See insights for \(profile.name)")
      }

      actionMenu
    }
    .padding(16)
    .frame(maxWidth: .infinity)
    .background(
      isSelected ? themeManager.themeColor.opacity(0.4) : Color.clear,
      in: RoundedRectangle(cornerRadius: 16, style: .continuous)
    )
    .onGeometryChange(for: Bool.self) { geometry in
      // Reserve room for profile details, the chart, the action menu, and padding.
      geometry.size.width > 520
    } action: { hasRoom in
      hasRoomForMiniChart = hasRoom
    }
  }

  private var actionMenu: some View {
    Menu {

      Button(action: onStatsTapped) {
        Label("Insights", systemImage: "chart.line.uptrend.xyaxis")
      }

      Button(action: onEditTapped) {
        Label("Edit", systemImage: "pencil")
      }

      if isActive {
        Button(action: onStopTapped) {
          Label(activeAction.title, systemImage: activeAction.systemImageName)
        }
        .disabled(!canStop)
      } else {
        Button(action: onStartTapped) {
          Label("Start", systemImage: "play.fill")
        }
        .disabled(!canStart)
      }
    } label: {
      Image(systemName: "ellipsis")
        .font(.system(size: 16, weight: .semibold))
        .foregroundStyle(AimPalette.muted)
        .frame(width: 32, height: 44)
        .contentShape(Rectangle())
    }
    .accessibilityLabel("Options for \(profile.name)")
  }
}

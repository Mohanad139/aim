//
//  ProfileSelectionIntent.swift
//  AimWidget
//
//

import AppIntents
import Foundation

// MARK: - Profile Entity for Widget Configuration
struct WidgetProfileEntity: AppEntity {
  let id: String
  let name: String

  init(id: String, name: String) {
    self.id = id
    self.name = name
  }

  static var typeDisplayRepresentation = TypeDisplayRepresentation(
    name: "Profile"
  )

  static var defaultQuery = WidgetProfileQuery()

  var displayRepresentation: DisplayRepresentation {
    DisplayRepresentation(title: "\(name)")
  }
}

// MARK: - Profile Query for Widget Configuration
struct WidgetProfileQuery: EntityQuery {
  func entities(for identifiers: [WidgetProfileEntity.ID]) async throws -> [WidgetProfileEntity] {
    let profiles = try await WidgetDataStore.profiles()
    return identifiers.compactMap { id in profiles.first { $0.id == id } }
  }

  func suggestedEntities() async throws -> [WidgetProfileEntity] {
    try await WidgetDataStore.profiles()
  }

  func defaultResult() async -> WidgetProfileEntity? {
    return try? await suggestedEntities().first
  }
}

// MARK: - Widget Configuration Intent
struct ProfileSelectionIntent: WidgetConfigurationIntent {
  static var title: LocalizedStringResource = "Pick a Profile"
  static var description = IntentDescription("Pick the profile this widget shows")

  @Parameter(title: "History view", default: .week)
  var activityPeriod: WidgetActivityPeriod

  @Parameter(title: "Profile", description: "Which profile this widget tracks")
  var profile: WidgetProfileEntity?

  @Parameter(
    title: "Start From Widget",
    description: "Tapping starts the profile right away instead of opening Aim")
  var useProfileURL: Bool?

  init() {
    self.useProfileURL = false
  }

  init(profile: WidgetProfileEntity?, useProfileURL: Bool = false) {
    self.profile = profile
    self.useProfileURL = useProfileURL
  }
}

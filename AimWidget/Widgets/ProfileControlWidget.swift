import AppIntents
import SwiftUI
import WidgetKit

struct ProfileControlWidget: Widget {
  let kind = "ProfileControlWidget"

  var body: some WidgetConfiguration {
    AppIntentConfiguration(
      kind: kind, intent: ProfileSelectionIntent.self, provider: ProfileControlProvider()
    ) { entry in
      ProfileWidgetEntryView(entry: entry)
        .containerBackground(for: .widget) {
          ProfileWidgetBackground()
        }
    }
    .configurationDisplayName("Aim Profile")
    .description(
      "See where your attention went: a week of bars, a month of squares, and your profile in your colors."
    )
    .supportedFamilies([
      .systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline,
    ])
  }
}

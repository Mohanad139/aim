import AppIntents

enum WidgetActivityPeriod: String, AppEnum {
  case week
  case month

  static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "History view")
  static var caseDisplayRepresentations: [Self: DisplayRepresentation] = [
    .week: "Week bars",
    .month: "Month squares",
  ]
}

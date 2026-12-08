//
//  AimWidgetBundle.swift
//  AimWidget
//
//

import SwiftUI
import WidgetKit

@main
struct AimWidgetBundle: WidgetBundle {
  var body: some Widget {
    ProfileControlWidget()
    AimWidgetLiveActivity()
    ProfileSessionControl()
    BreakSessionControl()
  }
}

//
//  mtb_widgetsBundle.swift
//  mtb-widgets
//
//  Created by Thomas Myrseth on 12/02/2026.
//

import WidgetKit
import SwiftUI

@main
struct mtb_widgetsBundle: WidgetBundle {
    var body: some Widget {
        WeeklyDistanceWidget()
        TotalDistanceWidget()
        mtb_widgetsControl()
        mtb_widgetsLiveActivity()
    }
}

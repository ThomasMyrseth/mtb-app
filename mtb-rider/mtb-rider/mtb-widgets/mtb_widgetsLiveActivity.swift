//
//  mtb_widgetsLiveActivity.swift
//  mtb-widgets
//
//  Created by Thomas Myrseth on 12/02/2026.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct mtb_widgetsAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Dynamic stateful properties about your activity go here!
        var emoji: String
    }

    // Fixed non-changing properties about your activity go here!
    var name: String
}

struct mtb_widgetsLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: mtb_widgetsAttributes.self) { context in
            // Lock screen/banner UI goes here
            VStack {
                Text("Hello \(context.state.emoji)")
            }
            .activityBackgroundTint(Color.cyan)
            .activitySystemActionForegroundColor(Color.black)

        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI goes here.  Compose the expanded UI through
                // various regions, like leading/trailing/center/bottom
                DynamicIslandExpandedRegion(.leading) {
                    Text("Leading")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("Trailing")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Bottom \(context.state.emoji)")
                    // more content
                }
            } compactLeading: {
                Text("L")
            } compactTrailing: {
                Text("T \(context.state.emoji)")
            } minimal: {
                Text(context.state.emoji)
            }
            .widgetURL(URL(string: "http://www.apple.com"))
            .keylineTint(Color.red)
        }
    }
}

extension mtb_widgetsAttributes {
    fileprivate static var preview: mtb_widgetsAttributes {
        mtb_widgetsAttributes(name: "World")
    }
}

extension mtb_widgetsAttributes.ContentState {
    fileprivate static var smiley: mtb_widgetsAttributes.ContentState {
        mtb_widgetsAttributes.ContentState(emoji: "😀")
     }
     
     fileprivate static var starEyes: mtb_widgetsAttributes.ContentState {
         mtb_widgetsAttributes.ContentState(emoji: "🤩")
     }
}

#Preview("Notification", as: .content, using: mtb_widgetsAttributes.preview) {
   mtb_widgetsLiveActivity()
} contentStates: {
    mtb_widgetsAttributes.ContentState.smiley
    mtb_widgetsAttributes.ContentState.starEyes
}

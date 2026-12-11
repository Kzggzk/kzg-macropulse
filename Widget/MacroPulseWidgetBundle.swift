import SwiftUI
import WidgetKit

/// MacroPulse v1.02 Widget Extension Entry Point serving all 6 Lock Screen & Home Screen widget families.
@main
public struct MacroPulseWidgetBundle: WidgetBundle {
    public init() {}

    public var body: some Widget {
        MacroPulseWidget()
    }
}

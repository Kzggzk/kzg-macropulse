import SwiftUI

@main
@MainActor
public struct MacroPulseApp: App {
    @StateObject private var viewModel = MacroPulseViewModel()

    public init() {}

    public var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .environment(\.locale, viewModel.locale)
                .preferredColorScheme(viewModel.preferredColorScheme)
        }
    }
}

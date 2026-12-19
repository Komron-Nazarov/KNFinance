import Foundation
import SwiftUI
import UIKit

@main
struct KNFinanceApp: App {
    @State private var dependencies = AppDependencies.live()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(dependencies.settings)
                .environment(dependencies.session)
                .environment(dependencies.store)
                .environment(dependencies.router)
                .preferredColorScheme(dependencies.settings.appearance.colorScheme)
                .tint(Theme.brand)
        }
    }
}

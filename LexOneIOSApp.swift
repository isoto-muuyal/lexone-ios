import SwiftUI

@main
struct LexOneIOSApp: App {
    var body: some Scene {
        WindowGroup {
            DashboardView(viewModel: DashboardViewModel())
        }
    }
}

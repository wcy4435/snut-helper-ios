import SwiftUI

@main
struct SnutHelperApp: App {
    @StateObject private var vm = AppViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(vm)
                .tint(vm.skin.accentColor)
                .preferredColorScheme(vm.preferredColorScheme)
        }
    }
}

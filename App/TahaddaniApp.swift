import SwiftUI

@main
struct TahaddaniApp: App {
    @StateObject private var game = Game()
    @StateObject private var store = Store()
    @StateObject private var center = GameCenter()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(game)
                .environmentObject(store)
                .environmentObject(center)
                .onAppear {
                    center.game = game
                    center.authenticate()
                }
        }
    }
}

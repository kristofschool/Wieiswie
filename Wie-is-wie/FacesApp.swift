import SwiftUI

@main
struct FacesApp: App {
    @StateObject var store = ClassStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}

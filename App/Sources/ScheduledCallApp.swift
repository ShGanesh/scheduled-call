import SwiftUI

@main
struct ScheduledCallApp: App {
    @StateObject private var scheduler = Scheduler.shared

    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(scheduler)
        }
    }
}

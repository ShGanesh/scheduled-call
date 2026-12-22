import Foundation
import UIKit

/// Holds one scheduled call: keeps the app awake until the time, then rings.
final class Scheduler: ObservableObject {
    static let shared = Scheduler()
    @Published private(set) var fireDate: Date?
    let calls = CallController()
    private let keepAlive = KeepAlive()
    private var timer: Timer?
    private var name = ""

    private init() {
        let center = NotificationCenter.default
        center.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { _ in
            if self.fireDate != nil { Log.shared.add("app in background, waiting") }
        }
        center.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { _ in
            if self.fireDate != nil { Log.shared.add("app back in front") }
        }
        center.addObserver(forName: UIApplication.willTerminateNotification, object: nil, queue: .main) { _ in
            if self.fireDate != nil { Log.shared.add("app closed by the system: the call will not ring") }
        }
    }

    func schedule(at date: Date, name: String) {
        cancel(silently: true)
        self.name = name.trimmingCharacters(in: .whitespaces).isEmpty ? "Unknown" : name
        fireDate = date
        keepAlive.start()
        let t = Timer(fire: date, interval: 0, repeats: false) { [weak self] _ in self?.fire() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
        let f = DateFormatter()
        f.timeStyle = .medium
        Log.shared.add("call scheduled for \(f.string(from: date))")
    }

    func cancel(silently: Bool = false) {
        timer?.invalidate()
        timer = nil
        if fireDate != nil && !silently { Log.shared.add("cancelled") }
        fireDate = nil
        keepAlive.stop()
    }

    private func fire() {
        let late = fireDate.map { Date().timeIntervalSince($0) } ?? 0
        timer = nil
        fireDate = nil
        keepAlive.stop()
        let state: String
        switch UIApplication.shared.applicationState {
        case .active: state = "in front"
        case .background: state = "in background"
        default: state = "inactive"
        }
        Log.shared.add(String(format: "time reached (%.1f s late, app %@): ringing", late, state))
        calls.ring(name: name) { error in
            Log.shared.add(error.map { "could not ring: \($0.localizedDescription)" } ?? "ringing now")
        }
    }
}

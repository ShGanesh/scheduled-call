import Foundation

/// Step-by-step record shown on screen and kept across launches, so a failed ring can be traced afterwards.
final class Log: ObservableObject {
    static let shared = Log()
    @Published private(set) var lines: [String]
    private let key = "log.lines"
    private let maxLines = 200
    private let fmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "dd MMM HH:mm:ss"
        return f
    }()

    private init() {
        lines = UserDefaults.standard.stringArray(forKey: key) ?? []
    }

    func add(_ text: String) {
        let line = "\(fmt.string(from: Date()))  \(text)"
        DispatchQueue.main.async {
            self.lines.insert(line, at: 0)
            if self.lines.count > self.maxLines { self.lines.removeLast(self.lines.count - self.maxLines) }
            UserDefaults.standard.set(self.lines, forKey: self.key)
        }
    }

    func clear() {
        lines = []
        UserDefaults.standard.removeObject(forKey: key)
    }
}

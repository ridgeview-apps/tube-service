import Models

extension Sequence where Element == StopNotice {

    /// Closures first, without repeats.
    func prioritised() -> [StopNotice] {
        var notices = [StopNotice]()
        // Sorted before removing duplicates, so a duplicate keeps its highest priority
        for notice in sorted(by: { $0.priority < $1.priority }) where !notices.contains(where: { $0.text == notice.text }) {
            notices.append(notice)
        }
        return notices
    }
}

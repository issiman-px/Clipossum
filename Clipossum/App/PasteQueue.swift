/// Clips that are pasted one after another, one for each press of the shortcut.
final class PasteQueue {
    private(set) var items: [ClipItem] = [] {
        didSet { if items.isEmpty != oldValue.isEmpty { onActivityChange() } }
    }
    /// Called when the queue becomes empty or stops being empty.
    var onActivityChange: () -> Void = {}

    /// Returns `false` if the clip no longer exists.
    private let paste: (ClipItem) async -> Bool
    private var lastPaste: Task<Void, Never>?

    init(paste: @escaping (ClipItem) async -> Bool) {
        self.paste = paste
    }

    func start(with items: [ClipItem]) { self.items = items }
    func clear() { items = [] }

    /// Quick presses wait for each other. Otherwise a clip could replace the previous one too early.
    @discardableResult
    func pasteNext() -> Task<Void, Never> {
        let previous = lastPaste
        let task = Task {
            await previous?.value
            await pasteFirstExisting()
        }
        lastPaste = task
        return task
    }

    private func pasteFirstExisting() async {
        while items.isEmpty == false {
            let item = items.removeFirst()
            if await paste(item) { return }
        }
    }
}

import AppKit
import Observation

/// State and behaviour of the history window.
@Observable
final class HistoryModel {
    var query = "" { didSet { if query != oldValue { resetAndReload() } } }
    var filter = HistoryFilter.all { didSet { if filter != oldValue { resetAndReload() } } }
    /// Shows only clips from this app.
    var appID: SourceApp.ID? { didSet { if appID != oldValue { resetAndReload() } } }
    var selectedID: ClipItem.ID?

    private(set) var items: [ClipItem] = []
    private(set) var apps: [SourceApp] = []
    private(set) var target = FocusTarget.none
    private(set) var errorMessage: String?
    private(set) var canUndoDelete = false
    /// Clips to paste one after another, in the order they were marked.
    private(set) var queue: [ClipItem] = []
    /// Changes whenever the window opens, so the view can focus the search field again.
    private(set) var presentationCount = 0

    let store: ClipStore
    let settings: AppSettings

    @ObservationIgnored var onChoose: (ClipItem, ClipAction) -> Void = { _, _ in }
    @ObservationIgnored var onPasteQueue: ([ClipItem]) -> Void = { _ in }
    @ObservationIgnored var onClose: () -> Void = {}

    @ObservationIgnored private var reloadTask: Task<Void, Never>?
    @ObservationIgnored private var limit = pageSize
    @ObservationIgnored private var lastDeleted: DeletedClip?
    @ObservationIgnored private var lastMouseLocation = CGPoint.zero

    private static let pageSize = 100

    init(store: ClipStore, settings: AppSettings) {
        self.store = store
        self.settings = settings
    }

    var selectedItem: ClipItem? { items.first { $0.id == selectedID } }

    var willPaste: Bool {
        settings.pastesAutomatically && AccessibilityPermission.isGranted && target.acceptsPaste
    }

    // MARK: - Loading

    /// Resets search and selection before the window is shown.
    func prepare(for target: FocusTarget) async {
        self.target = target
        query = ""
        filter = .all
        appID = nil
        selectedID = nil
        errorMessage = nil
        queue = []
        limit = Self.pageSize
        lastMouseLocation = NSEvent.mouseLocation
        presentationCount += 1
        reloadTask?.cancel()
        // A failure here only hides the app filter. Broken histories are reported by `reload`.
        apps = (try? await store.sourceApps()) ?? []
        await reload()
    }

    /// Frees list memory while the window is closed.
    func release() {
        reloadTask?.cancel()
        items = []
        apps = []
        queue = []
        selectedID = nil
        lastDeleted = nil
        canUndoDelete = false
    }

    func reload() async {
        do {
            let search = HistorySearch(query: query, selectedApp: appID, apps: apps)
            let result = try await store.items(
                matching: search.text, filter: filter, appIDs: search.appIDs, limit: limit
            )
            guard Task.isCancelled == false else { return }
            items = result
            if selectedItem == nil { selectedID = items.first?.id }
        } catch {
            guard Task.isCancelled == false else { return }
            errorMessage = error.localizedDescription
        }
    }

    func loadMoreIfNeeded(after item: ClipItem) {
        guard item.id == items.last?.id, items.count == limit else { return }
        limit += Self.pageSize
        scheduleReload()
    }

    private func resetAndReload() {
        limit = Self.pageSize
        selectedID = nil
        scheduleReload()
    }

    private func scheduleReload() {
        reloadTask?.cancel()
        reloadTask = Task { await reload() }
    }

    /// Limits the list to the app of the selected clip, or shows all apps again.
    func toggleAppFilter() {
        appID = appID == nil ? selectedItem?.sourceBundleID : nil
    }

    // MARK: - Selection

    func moveSelection(by offset: Int) {
        guard items.isEmpty == false else { return }
        let current = items.firstIndex { $0.id == selectedID } ?? 0
        selectedID = items[min(max(current + offset, 0), items.count - 1)].id
    }

    func selectFirst() { selectedID = items.first?.id }
    func selectLast() { selectedID = items.last?.id }

    /// Follows the pointer only if it really moved, so scrolling by keyboard keeps its selection.
    func hover(over item: ClipItem) {
        let location = NSEvent.mouseLocation
        guard location != lastMouseLocation else { return }
        lastMouseLocation = location
        selectedID = item.id
    }

    // MARK: - Actions

    func choose(_ item: ClipItem, action: ClipAction = .automatic) {
        onChoose(item, action)
    }

    func chooseSelected(_ action: ClipAction = .automatic) {
        guard let selectedItem else { return }
        choose(selectedItem, action: action)
    }

    /// Return pastes the marked clips, or the selected one if nothing is marked.
    func confirm() {
        if queue.isEmpty { chooseSelected() } else { onPasteQueue(queue) }
    }

    func toggleQueued(_ item: ClipItem) {
        if let position = queuePosition(of: item) {
            queue.remove(at: position - 1)
        } else {
            queue.append(item)
        }
    }

    func clearQueue() { queue = [] }

    /// Counts from one.
    func queuePosition(of item: ClipItem) -> Int? {
        queue.firstIndex { $0.id == item.id }.map { $0 + 1 }
    }

    func choose(at index: Int) {
        guard items.indices.contains(index) else { return }
        choose(items[index])
    }

    func togglePin(_ item: ClipItem) async {
        await perform { try await self.store.setPinned(item.isPinned == false, id: item.id) }
    }

    func delete(_ item: ClipItem) async {
        queue.removeAll { $0.id == item.id }
        // Selects the neighbour first, so several clips can be deleted in a row.
        if selectedID == item.id, let index = items.firstIndex(where: { $0.id == item.id }) {
            let neighbour = index + 1 < items.count ? index + 1 : index - 1
            selectedID = items.indices.contains(neighbour) ? items[neighbour].id : nil
        }
        await perform {
            self.lastDeleted = try await self.store.delete(item.id)
            self.canUndoDelete = self.lastDeleted != nil
        }
    }

    func undoDelete() async {
        guard let lastDeleted else { return }
        self.lastDeleted = nil
        canUndoDelete = false
        await perform { self.selectedID = try await self.store.restore(lastDeleted) }
    }

    private func perform(_ work: () async throws -> Void) async {
        do {
            try await work()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        await reload()
    }
}

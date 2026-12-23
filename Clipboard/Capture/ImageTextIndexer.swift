import Foundation
import OSLog

/// Makes stored images searchable, one at a time and only when there is something to do.
final class ImageTextIndexer {
    private let store: ClipStore
    private let settings: AppSettings
    private let recognize: (Data) async throws -> String
    private var task: Task<Void, Never>?
    private var hasNewImages = false
    private let logger = Logger(category: "ImageText")

    init(
        store: ClipStore,
        settings: AppSettings,
        recognize: @escaping (Data) async throws -> String = TextRecognizer.text
    ) {
        self.store = store
        self.settings = settings
        self.recognize = recognize
    }

    /// Call whenever images may have been added. Returns the running work.
    @discardableResult
    func update() -> Task<Void, Never>? {
        guard settings.recognizesImageText else {
            stop()
            return nil
        }
        hasNewImages = true
        if let task { return task }
        let task = Task {
            await indexImages()
            // After a cancellation, `task` may already belong to newer work.
            if Task.isCancelled == false { self.task = nil }
        }
        self.task = task
        return task
    }

    func stop() {
        hasNewImages = false
        task?.cancel()
        task = nil
    }

    private func indexImages() async {
        do {
            while hasNewImages {
                hasNewImages = false
                while Task.isCancelled == false, let image = try await store.nextImageWithoutText() {
                    let text = try await recognize(image.data)
                    try await store.setRecognizedText(text, for: image.id)
                }
            }
        } catch {
            logger.error("Reading text in an image failed: \(error.localizedDescription)")
        }
    }
}

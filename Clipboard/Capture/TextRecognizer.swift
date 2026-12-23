import Foundation
import Vision

/// Reads text in images, entirely on this Mac.
///
/// Vision keeps its models in memory once they are loaded. The work is therefore done by a second,
/// short-lived process of this app, which returns all memory when it exits.
nonisolated enum TextRecognizer {
    static let helperArgument = "--recognize-text"

    private static let maximumLength = 20_000
    /// Generous, because macOS prepares its model on first use, which can take half a minute.
    private static let helperTimeout: UInt32 = 180

    /// Throws if the helper could not do its work, so the image can be tried again later.
    /// Unreadable images result in an empty text.
    static func text(in image: Data) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            // Waiting for a process blocks its thread, which must not be one of Swift's own.
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(with: Result { try runHelper(with: image) })
            }
        }
    }

    private static func runHelper(with image: Data) throws -> String {
        let process = Process()
        let input = Pipe()
        let output = Pipe()
        process.executableURL = Bundle.main.executableURL
        process.arguments = [helperArgument]
        process.environment = [:]
        process.qualityOfService = .utility
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice

        // Without this, a crashing helper would take the app down with it.
        _ = fcntl(input.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1)
        try process.run()
        try? input.fileHandleForWriting.write(contentsOf: image)
        try? input.fileHandleForWriting.close()
        let result = try? output.fileHandleForReading.readToEnd()
        process.waitUntilExit()

        if process.terminationReason == .uncaughtSignal, process.terminationStatus == SIGALRM {
            throw POSIXError(.ETIMEDOUT)
        }
        guard process.terminationStatus == 0, let result else { return "" }
        return String(decoding: result, as: UTF8.self)
    }

    // MARK: - Inside the helper

    /// Reads an image from standard input and writes its text to standard output.
    static func runAsHelper() {
        // The system ends the process if recognition ever hangs.
        alarm(helperTimeout)
        let image = FileHandle.standardInput.readDataToEndOfFile()
        FileHandle.standardOutput.write(Data(recognizeText(in: image).utf8))
    }

    private static func recognizeText(in image: Data) -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        do {
            try VNImageRequestHandler(data: image).perform([request])
        } catch {
            return ""
        }
        let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        return String(lines.joined(separator: "\n").prefix(maximumLength))
    }
}

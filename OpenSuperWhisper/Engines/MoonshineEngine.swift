import Foundation
import MoonshineVoice

class MoonshineEngine: TranscriptionEngine {
    var engineName: String { "Moonshine" }
    var onProgressUpdate: ((Float) -> Void)?
    var isModelLoaded: Bool { transcriber != nil }

    private var transcriber: Transcriber?
    private var isCancelled = false
    private let audioConverter = WhisperEngine()

    func initialize() async throws {
        guard MoonshineModelManager.isDownloaded() else {
            throw TranscriptionError.contextInitializationFailed
        }
        transcriber = try Transcriber(
            modelPath: MoonshineModelManager.modelPath.path,
            modelArch: MoonshineModelManager.modelArch
        )
    }

    func transcribeAudio(url: URL, settings: Settings) async throws -> String {
        guard let transcriber else { throw TranscriptionError.contextInitializationFailed }
        isCancelled = false
        onProgressUpdate?(0.05)

        guard let samples = try await audioConverter.convertAudioToPCM(fileURL: url), !samples.isEmpty else {
            throw TranscriptionError.audioConversionFailed
        }
        try Task.checkCancellation()

        let transcript = try transcriber.transcribeWithoutStreaming(audioData: samples, sampleRate: 16000)
        guard !isCancelled else { throw CancellationError() }

        var text = transcript.lines.map(\.text).joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        if settings.shouldApplyAsianAutocorrect, !text.isEmpty {
            text = AutocorrectWrapper.format(text)
        }
        onProgressUpdate?(1.0)
        return text
    }

    func cancelTranscription() { isCancelled = true }
    func getSupportedLanguages() -> [String] { ["en"] }
}

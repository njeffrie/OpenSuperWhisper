import Foundation
import MoonshineVoice

enum MoonshineModelManager {
    static let name = "Moonshine Medium Streaming"
    static let description = "English, 245M parameters (medium streaming)"
    static let modelArch: ModelArch = .mediumStreaming

    private static let downloadBaseURL = URL(string: "https://download.moonshine.ai/model/medium-streaming-en/quantized")!
    static let components = [
        "adapter.ort", "cross_kv.ort", "decoder_kv.ort", "encoder.ort",
        "frontend.ort", "streaming_config.json", "tokenizer.bin",
        "decoder_kv_with_attention.ort"
    ]

    static var modelsDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent(Bundle.main.bundleIdentifier!)
            .appendingPathComponent("moonshine-models")
    }

    static var modelPath: URL {
        modelsDirectory.appendingPathComponent(
            downloadBaseURL.absoluteString.replacingOccurrences(of: "https://", with: ""),
            isDirectory: true
        )
    }

    static func isDownloaded() -> Bool {
        components.allSatisfy {
            FileManager.default.fileExists(atPath: modelPath.appendingPathComponent($0).path)
        }
    }

    static func download(progress: @escaping (Double) -> Void) async throws -> URL {
        if isDownloaded() {
            await MainActor.run { progress(1.0) }
            return modelPath
        }
        try FileManager.default.createDirectory(at: modelPath, withIntermediateDirectories: true)

        for (index, component) in components.enumerated() {
            try Task.checkCancellation()
            let destination = modelPath.appendingPathComponent(component)
            if !FileManager.default.fileExists(atPath: destination.path) {
                let url = downloadBaseURL.appendingPathComponent(component)
                let (location, _) = try await URLSession.shared.download(from: url)
                try FileManager.default.moveItem(at: location, to: destination)
            }
            await MainActor.run {
                progress(Double(index + 1) / Double(components.count))
            }
        }
        return modelPath
    }
}

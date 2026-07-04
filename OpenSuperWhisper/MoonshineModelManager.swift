import Foundation
import MoonshineVoice

enum MoonshineModelManager {
    static let mediumStreamingID = "medium-streaming-en"
    static let mediumStreaming = ModelSpec(
        id: mediumStreamingID,
        name: "Moonshine Medium Streaming",
        description: "Best accuracy (245M params, beats Whisper Large v3)",
        downloadURL: "https://download.moonshine.ai/model/medium-streaming-en/quantized",
        modelArch: .mediumStreaming,
        components: [
            "adapter.ort", "cross_kv.ort", "decoder_kv.ort", "encoder.ort",
            "frontend.ort", "streaming_config.json", "tokenizer.bin",
            "decoder_kv_with_attention.ort"
        ]
    )

    struct ModelSpec {
        let id: String
        let name: String
        let description: String
        let downloadURL: String
        let modelArch: ModelArch
        let components: [String]

        var cachePath: String {
            downloadURL.replacingOccurrences(of: "https://", with: "")
        }
    }

    static var modelsDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent(Bundle.main.bundleIdentifier!)
            .appendingPathComponent("moonshine-models")
    }

    static func modelPath(for model: ModelSpec) -> URL {
        modelsDirectory.appendingPathComponent(model.cachePath)
    }

    static func isDownloaded(_ model: ModelSpec = mediumStreaming) -> Bool {
        let root = modelPath(for: model)
        return model.components.allSatisfy {
            FileManager.default.fileExists(atPath: root.appendingPathComponent($0).path)
        }
    }

    static func download(
        _ model: ModelSpec = mediumStreaming,
        progress: @escaping (Double) -> Void
    ) async throws -> URL {
        let root = modelPath(for: model)
        if isDownloaded(model) {
            await MainActor.run { progress(1.0) }
            return root
        }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)

        for (index, component) in model.components.enumerated() {
            try Task.checkCancellation()
            let destination = root.appendingPathComponent(component)
            if !FileManager.default.fileExists(atPath: destination.path) {
                let url = URL(string: "\(model.downloadURL)/\(component)")!
                let (location, _) = try await URLSession.shared.download(from: url)
                try FileManager.default.moveItem(at: location, to: destination)
            }
            await MainActor.run {
                progress(Double(index + 1) / Double(model.components.count))
            }
        }
        return root
    }
}

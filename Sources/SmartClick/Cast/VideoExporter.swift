#if canImport(AVFoundation)
import Foundation
import AVFoundation

public actor VideoExporter {
    public static func exportVideo(sourceUrl: URL) async throws -> URL {
        let asset = AVAsset(url: sourceUrl)
        guard let exportSession = AVAssetExportSession(asset: asset, presetName: AVAssetExportPreset1920x1080) else {
            throw NSError(domain: "VideoExporter", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to create export session"])
        }

        let outputDirectory = FileManager.default.temporaryDirectory
        let outputUrl = outputDirectory.appendingPathComponent("smartclick_video_\(UUID().uuidString).mp4")

        try? FileManager.default.removeItem(at: outputUrl)

        exportSession.outputURL = outputUrl
        exportSession.outputFileType = .mp4
        exportSession.shouldOptimizeForNetworkUse = true

        await exportSession.export()

        if exportSession.status == .completed {
            return outputUrl
        } else {
            let error = exportSession.error ?? NSError(domain: "VideoExporter", code: -2, userInfo: [NSLocalizedDescriptionKey: "Export failed"])
            throw error
        }
    }
}
#endif

import AppKit

/// One screenshot, held in a temporary file until it is sent somewhere.
final class Shot {
    let url: URL
    let stamp: String
    let time: String
    var choices: [Choice] = []

    init(now: Date = Date()) {
        stamp = Shot.format(now, "yyyy-MM-dd 'at' HH.mm.ss")
        time = Shot.format(now, "HH:mm")
        url = FileManager.default.temporaryDirectory.appendingPathComponent("ClaudeShot \(stamp).png")
    }

    var exists: Bool { FileManager.default.fileExists(atPath: url.path) }

    func remove() {
        try? FileManager.default.removeItem(at: url)
    }

    func moveToScreenshotFolder() {
        let target = ScreenshotFolder.url.appendingPathComponent("Screenshot \(stamp).png")
        try? FileManager.default.moveItem(at: url, to: target)
    }

    func info() -> ShotInfo {
        let data = (try? Data(contentsOf: url)) ?? Data()
        let rep = NSBitmapImageRep(data: data)
        return ShotInfo(
            thumb: Thumbnail.dataURL(from: rep),
            dims: "\(rep?.pixelsWide ?? 0) × \(rep?.pixelsHigh ?? 0) px",
            bytes: ByteCountFormatter.string(fromByteCount: Int64(data.count), countStyle: .file),
            time: time,
            saveTo: ScreenshotFolder.url.lastPathComponent
        )
    }

    private static func format(_ date: Date, _ pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }
}

struct ShotInfo: Encodable {
    let thumb: String
    let dims: String
    let bytes: String
    let time: String
    let saveTo: String
}

enum ScreenshotFolder {
    /// The folder macOS saves screenshots to, as set in the Screenshot app options.
    static var url: URL {
        let custom = UserDefaults(suiteName: "com.apple.screencapture")?.string(forKey: "location")
        let path = (custom ?? "~/Desktop") as NSString
        return URL(fileURLWithPath: path.expandingTildeInPath, isDirectory: true)
    }
}

enum Thumbnail {
    static let maxPixels = 640

    static func dataURL(from rep: NSBitmapImageRep?) -> String {
        guard let rep, let cgImage = rep.cgImage else { return "" }
        let scale = min(1, Double(maxPixels) / Double(max(rep.pixelsWide, rep.pixelsHigh)))
        let width = Int(Double(rep.pixelsWide) * scale), height = Int(Double(rep.pixelsHigh) * scale)
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return "" }
        context.interpolationQuality = .high
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let scaled = context.makeImage(),
              let png = NSBitmapImageRep(cgImage: scaled).representation(using: .png, properties: [:]) else { return "" }
        return "data:image/png;base64," + png.base64EncodedString()
    }
}

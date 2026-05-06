import UIKit

enum ImageStoreError: Error {
    case encodingFailed
    case missing
}

enum ImageStore {
    private static var root: URL {
        let fm = FileManager.default
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("attempts", isDirectory: true)
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    static func save(_ image: UIImage, id: UUID) throws -> String {
        guard let data = image.jpegData(compressionQuality: 0.85) else {
            throw ImageStoreError.encodingFailed
        }
        let url = root.appendingPathComponent("\(id.uuidString).jpg")
        try data.write(to: url, options: .atomic)
        return url.lastPathComponent
    }

    static func url(for fileName: String) -> URL {
        root.appendingPathComponent(fileName)
    }

    static func load(fileName: String) -> UIImage? {
        UIImage(contentsOfFile: url(for: fileName).path)
    }

    static func delete(fileName: String) {
        try? FileManager.default.removeItem(at: url(for: fileName))
    }
}

import Foundation

struct BaselineStore {
    let fileURL: URL

    init(fileURL: URL = AppPaths.baselineFile) {
        self.fileURL = fileURL
    }

    func load() throws -> BaselineProfile {
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder().decode(BaselineProfile.self, from: data)
    }

    func save(_ baseline: BaselineProfile) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(baseline)
        try data.write(to: fileURL, options: .atomic)
    }
}

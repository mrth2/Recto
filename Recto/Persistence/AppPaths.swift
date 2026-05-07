import Foundation

enum AppPaths {
    static var appSupportDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Recto", isDirectory: true)
    }

    static var baselineFile: URL {
        appSupportDirectory.appendingPathComponent("baseline.json")
    }
}

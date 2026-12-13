import Foundation

enum LocalProfile {
    static func trainingFile(
        defaults: UserDefaults = .standard,
        directory: URL = URL.applicationSupportDirectory.appending(path: "Fit Cult"),
        fileManager: FileManager = .default
    ) -> URL {
        let localFile = directory.appending(path: "training.json")
        // Keep opening the active profile from older builds without asking for sign-in.
        guard let previous = defaults.string(forKey: "fitcult.activeAccount"),
              previous.hasPrefix("google-"), previous.count == 71,
              previous.dropFirst(7).utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) })
        else { return localFile }
        let previousFile = directory.appending(path: "Accounts/\(previous)/training.json")
        return fileManager.fileExists(atPath: previousFile.path) ? previousFile : localFile
    }
}

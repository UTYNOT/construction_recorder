import Foundation

/// Resolves a stored attachment path to a file that actually exists.
///
/// We persist absolute paths under `Application Support/Attachments/`, but the
/// app-container UUID changes on reinstall / simulator data-reset, so an old
/// absolute path stops resolving (`fileExists == false`) and photos show as
/// placeholders and fail to upload. Re-anchoring by filename against the current
/// Application Support directory fixes both, with no data migration.
enum AttachmentPaths {
    static func resolvedURL(for storedPath: String) -> URL {
        let stored = URL(fileURLWithPath: storedPath)
        if FileManager.default.fileExists(atPath: storedPath) {
            return stored
        }
        if let dir = try? FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: false
        ) {
            let candidate = dir
                .appendingPathComponent("Attachments", isDirectory: true)
                .appendingPathComponent(stored.lastPathComponent)
            if FileManager.default.fileExists(atPath: candidate.path) {
                return candidate
            }
        }
        return stored
    }

    static func fileExists(for storedPath: String) -> Bool {
        FileManager.default.fileExists(atPath: resolvedURL(for: storedPath).path)
    }
}

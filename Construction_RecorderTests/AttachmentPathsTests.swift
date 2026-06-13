import Foundation
import Testing
@testable import Construction_Recorder

struct AttachmentPathsTests {
    @Test func reanchorsByFilenameWhenAbsolutePathIsStale() throws {
        // Simulate a file in the current container's Attachments dir.
        let support = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let dir = support.appendingPathComponent("Attachments", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let name = "test-\(UUID().uuidString).jpg"
        let real = dir.appendingPathComponent(name)
        try Data("x".utf8).write(to: real)
        defer { try? FileManager.default.removeItem(at: real) }

        // A stale absolute path from a previous install (different container UUID).
        let stale = "/var/old-container/Library/Application Support/Attachments/\(name)"
        #expect(AttachmentPaths.fileExists(for: stale))
        #expect(AttachmentPaths.resolvedURL(for: stale).lastPathComponent == name)
    }

    @Test func returnsStoredPathWhenItExists() throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).jpg")
        try Data("y".utf8).write(to: tmp)
        defer { try? FileManager.default.removeItem(at: tmp) }
        #expect(AttachmentPaths.resolvedURL(for: tmp.path).path == tmp.path)
    }

    @Test func missingEverywhereReturnsOriginal() {
        let bogus = "/no/such/Attachments/missing-\(UUID().uuidString).jpg"
        #expect(AttachmentPaths.fileExists(for: bogus) == false)
        #expect(AttachmentPaths.resolvedURL(for: bogus).path == bogus)
    }
}

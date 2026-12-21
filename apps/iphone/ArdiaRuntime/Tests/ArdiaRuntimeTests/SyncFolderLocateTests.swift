import ArdiaCoreKit
import Foundation
import Testing
@testable import ArdiaRuntime

@Suite("Finding the Mac's sync folder")
struct SyncFolderLocateTests {
  let root: URL

  init() throws {
    root = FileManager.default.temporaryDirectory.appending(path: "locate-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
  }

  func remove() { try? FileManager.default.removeItem(at: root) }

  @Test("A parent folder finds the Ardia Sync folder inside it, whatever its case")
  func findsChild() throws {
    defer { remove() }
    try FileManager.default.createDirectory(at: root.appending(path: "ardia sync"), withIntermediateDirectories: true)
    try FileManager.default.createDirectory(at: root.appending(path: "Other"), withIntermediateDirectories: true)
    #expect(SyncCoordinator.macFolderChild(in: root) == "ardia sync")
  }

  @Test("The Ardia Sync folder itself is used as is")
  func keepsChosenFolder() throws {
    defer { remove() }
    let chosen = root.appending(path: "Ardia Sync", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: chosen.appending(path: "Ardia Sync"), withIntermediateDirectories: true)
    #expect(SyncCoordinator.macFolderChild(in: chosen) == nil)
  }

  @Test("A folder without sync data stays without a subfolder")
  func emptyFolderHasNoData() async throws {
    defer { remove() }
    try FileManager.default.createDirectory(at: root.appending(path: "Ardia Sync"), withIntermediateDirectories: true)
    let entropy = try syncGenerateEntropy()
    let (check, subfolder) = await SyncCoordinator.locate(entropy: entropy, folder: root)
    #expect(check == .noSyncData)
    #expect(subfolder == nil)
  }

  @Test("The identity of a subfolder differs from its parent's")
  func identityFollowsSubfolder() {
    #expect(SyncCoordinator.identity(of: root, subfolder: nil) == SyncPairing.identity(of: root))
    #expect(SyncCoordinator.identity(of: root, subfolder: "Ardia Sync") == SyncPairing.identity(of: root.appending(path: "Ardia Sync", directoryHint: .isDirectory)))
  }
}

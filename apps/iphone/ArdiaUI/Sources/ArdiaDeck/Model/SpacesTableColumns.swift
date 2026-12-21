import ArdiaDesign
import Foundation

nonisolated public struct SpacesTableColumn: Identifiable, Hashable, Sendable {
  public var space: DeckSpace
  public var tabs: [DeckTab]

  public var id: String { space.id }

  public init(space: DeckSpace, tabs: [DeckTab]) {
    self.space = space
    self.tabs = tabs
  }
}

nonisolated public enum SpacesTableColumns {
  public static let localSpaceID = "local"

  public static func columns(snapshot: DeckSnapshot, fallbackLook: SpaceLook = .defaultLook) -> [SpacesTableColumn] {
    guard !snapshot.spaces.isEmpty else {
      let local = DeckSpace(id: localSpaceID, name: "Tabs", symbol: "square.on.square", look: fallbackLook)
      return [SpacesTableColumn(space: local, tabs: snapshot.tabs(on: .normal))]
    }
    return snapshot.spaces.map { space in
      SpacesTableColumn(space: space, tabs: snapshot.tabs(on: .normal, space: space.id))
    }
  }

  public static func showsSingleSpaceNote(snapshot: DeckSnapshot) -> Bool {
    snapshot.spaces.count <= 1
  }
}

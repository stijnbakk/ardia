import ArdiaDesign
import Testing
@testable import ArdiaDeck

struct SpacesTableColumnsTests {
  private static let home = DeckSpace(id: "home", name: "Home", look: .defaultLook)
  private static let work = DeckSpace(id: "work", name: "Work", look: .defaultLook)

  private static func tab(_ id: String, space: String?, isPrivate: Bool = false) -> DeckTab {
    DeckTab(id: id, url: "https://example.com/\(id)", title: id, host: "example.com", isPrivate: isPrivate, spaceId: space)
  }

  @Test func `groups tabs under their space in snapshot order`() {
    let snapshot = DeckSnapshot(
      tabs: [Self.tab("a", space: "work"), Self.tab("b", space: "home"), Self.tab("c", space: "work")],
      spaces: [Self.work, Self.home],
      currentSpaceId: "work"
    )
    let columns = SpacesTableColumns.columns(snapshot: snapshot)
    #expect(columns.map(\.space.id) == ["work", "home"])
    #expect(columns.map { $0.tabs.map(\.id) } == [["a", "c"], ["b"]])
  }

  @Test func `tabs without a space belong to the first space`() {
    let snapshot = DeckSnapshot(
      tabs: [Self.tab("loose", space: nil), Self.tab("home", space: "home")],
      spaces: [Self.work, Self.home],
      currentSpaceId: "home"
    )
    let columns = SpacesTableColumns.columns(snapshot: snapshot)
    #expect(columns.map { $0.tabs.map(\.id) } == [["loose"], ["home"]])
  }

  @Test func `incognito tabs never appear`() {
    let snapshot = DeckSnapshot(
      tabs: [Self.tab("secret", space: "work", isPrivate: true), Self.tab("open", space: "work")],
      spaces: [Self.work, Self.home],
      currentSpaceId: "work"
    )
    let columns = SpacesTableColumns.columns(snapshot: snapshot)
    #expect(columns.first?.tabs.map(\.id) == ["open"])
    #expect(columns.allSatisfy { $0.tabs.allSatisfy { !$0.isPrivate } })
  }

  @Test func `a single space shows the sync note`() {
    let snapshot = DeckSnapshot(tabs: [Self.tab("a", space: nil)], spaces: [Self.work], currentSpaceId: "work")
    #expect(SpacesTableColumns.columns(snapshot: snapshot).count == 1)
    #expect(SpacesTableColumns.showsSingleSpaceNote(snapshot: snapshot))
  }

  @Test func `several spaces hide the sync note`() {
    let snapshot = DeckSnapshot(spaces: [Self.work, Self.home], currentSpaceId: "work")
    #expect(!SpacesTableColumns.showsSingleSpaceNote(snapshot: snapshot))
  }

  @Test func `without synced spaces every open tab shows in one local column`() {
    let snapshot = DeckSnapshot(tabs: [Self.tab("a", space: nil), Self.tab("b", space: nil), Self.tab("p", space: nil, isPrivate: true)])
    let columns = SpacesTableColumns.columns(snapshot: snapshot)
    #expect(columns.map(\.space.id) == [SpacesTableColumns.localSpaceID])
    #expect(columns.first?.tabs.map(\.id) == ["a", "b"])
    #expect(SpacesTableColumns.showsSingleSpaceNote(snapshot: snapshot))
  }
}

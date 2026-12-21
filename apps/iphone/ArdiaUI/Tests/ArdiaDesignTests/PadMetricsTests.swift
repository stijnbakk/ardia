import ArdiaDesign
import CoreGraphics
import SwiftUI
import Testing

struct PadMetricsTests {
  static let landscape = CGSize(width: 1210, height: 834)
  static let insets = EdgeInsets(top: 24, leading: 0, bottom: 20, trailing: 0)

  @Test func `the docked sidebar sits 11 from the left and below the status bar`() {
    let frame = PadMetrics.sidebarFrame(screen: Self.landscape, insets: Self.insets)
    #expect(frame == CGRect(x: 11, y: 28, width: 260, height: 795))
  }

  @Test func `a shown sidebar leaves the card to its right with 11 point gaps`() {
    let area = PadMetrics.cardArea(screen: Self.landscape, insets: Self.insets, sidebarShown: true, split: false)
    #expect(area == CGRect(x: 282, y: 28, width: 917, height: 795))
  }

  @Test func `a hidden sidebar lets the card use the full width inside the margins`() {
    let area = PadMetrics.cardArea(screen: Self.landscape, insets: Self.insets, sidebarShown: false, split: false)
    #expect(area == CGRect(x: 11, y: 28, width: 1188, height: 795))
  }

  @Test func `a hidden split insets the card 78 on both sides so the rails stay clear`() {
    let area = PadMetrics.cardArea(screen: Self.landscape, insets: Self.insets, sidebarShown: false, split: true)
    #expect(area == CGRect(x: 78, y: 28, width: 1054, height: 795))
  }

  @Test func `two panes share the card width with an 11 point gap`() {
    let card = CGRect(x: 282, y: 28, width: 917, height: 795)
    let panes = PadMetrics.panes(in: card, split: true)
    #expect(panes.leading == CGRect(x: 282, y: 28, width: 453, height: 795))
    #expect(panes.trailing == CGRect(x: 746, y: 28, width: 453, height: 795))
  }

  @Test func `a single pane takes the whole card area`() {
    let card = CGRect(x: 282, y: 28, width: 917, height: 795)
    #expect(PadMetrics.panes(in: card, split: false) == PadMetrics.Panes(leading: card, trailing: nil))
  }

  @Test func `the drop target covers the right half of the card area`() {
    let card = CGRect(x: 282, y: 28, width: 917, height: 795)
    #expect(PadMetrics.dropTarget(in: card) == CGRect(x: 740.5, y: 28, width: 458.5, height: 795))
  }

  @Test func `the tab rail is as tall as its items and centred on the sidebar band`() {
    let rail = PadMetrics.tabRailFrame(screen: Self.landscape, insets: Self.insets, tabCount: 2)
    #expect(rail.height == 212)
    #expect(rail.width == 56)
    #expect(rail.midY == 425.5)
  }

  @Test func `a long tab rail stops at the available height`() {
    let rail = PadMetrics.tabRailFrame(screen: Self.landscape, insets: Self.insets, tabCount: 40)
    #expect(rail.height == 795)
    #expect(rail.minY == 28)
  }

  @Test func `the tab rail shows as many tabs as fit and keeps the selected one in view`() {
    let slots = PadMetrics.tabSlots(height: 795)
    #expect(slots == 13)
    let shown = PadMetrics.shownTabs(Array(0..<40), selected: 30, slots: slots)
    #expect(shown.count == 13)
    #expect(shown.contains(30))
  }

  @Test func `every tab shows when they fit the rail`() {
    #expect(PadMetrics.shownTabs([1, 2, 3], selected: 2, slots: 5) == [1, 2, 3])
    #expect(PadMetrics.shownTabs([1, 2, 3], selected: 2, slots: 0).isEmpty)
  }

  @Test func `a finger height maps to a tab index and clamps at the ends`() {
    #expect(PadMetrics.railIndex(at: 0, count: 5) == 0)
    #expect(PadMetrics.railIndex(at: 52 * 2 + 10, count: 5) == 2)
    #expect(PadMetrics.railIndex(at: 9999, count: 5) == 4)
    #expect(PadMetrics.railIndex(at: -5, count: 5) == 0)
    #expect(PadMetrics.railIndex(at: 0, count: 0) == nil)
  }

  @Test func `the tool rail sits 11 from the right edge`() {
    let rail = PadMetrics.toolRailFrame(screen: Self.landscape, insets: Self.insets)
    #expect(rail.minX == 1143)
    #expect(rail.maxX == 1199)
    #expect(rail.height == PadMetrics.railHeight(items: 4))
  }
}

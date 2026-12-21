import CoreGraphics
import SwiftUI

nonisolated public enum PadMetrics {
  public static let inset: CGFloat = 11
  public static let onboardingWidth: CGFloat = 600
  public static let belowStatus: CGFloat = 4
  public static let intoHomeIndicator: CGFloat = 20
  public static let sidebarWidth: CGFloat = 260
  public static let sidebarPadding: CGFloat = DuoMetrics.sidebarPadding
  public static let sidebarBottom: CGFloat = 11
  public static let control: CGFloat = HitTarget.minimum
  public static let toolGlyph: CGFloat = 17
  public static let addressHeight: CGFloat = 46
  public static let addressRadius: CGFloat = Radius.field
  public static let addressInset: CGFloat = 12
  public static let addressGap: CGFloat = 8
  public static let addressGlyph: CGFloat = 15
  public static let footerGap: CGFloat = 6
  public static let tilesPerRow = 3
  public static let tileHeight: CGFloat = 56
  public static let segmentHeight: CGFloat = 32
  public static let segmentWidth: CGFloat = 64
  public static let segmentsFixed = 4
  public static let trackInset: CGFloat = 2
  public static let pageRadius: CGFloat = Radius.card
  public static let paneGap: CGFloat = 11
  public static let hiddenSplitInset: CGFloat = 78
  public static let focusRingWidth: CGFloat = 2
  public static let dropRingWidth: CGFloat = 2
  public static let railWidth: CGFloat = 56
  public static let railItem: CGFloat = HitTarget.minimum
  public static let railGap: CGFloat = 8
  public static let railPadding: CGFloat = 6
  public static let toolCount = 4
  public static let pillGap: CGFloat = 8
  public static let pillMaxWidth: CGFloat = 200
  public static let pillPadding: CGFloat = 12
  public static let scrubTolerance: CGFloat = 6
  public static let scrubScale: CGFloat = 1.1
  public static let emptyHeight: CGFloat = 56
  public static let emptyPadding: CGFloat = 24
  public static let dragSafetyTimeout: Duration = .seconds(4)
  public static let spacesPinch: CGFloat = 1.15
  public static let listTop: CGFloat = 10
  public static let spacesRestScale: CGFloat = 0.96

  public static let pageEdge = DuoMetrics.CardEdge(bordered: true, radius: pageRadius)

  public struct Panes: Hashable, Sendable {
    public var leading: CGRect
    public var trailing: CGRect?

    public init(leading: CGRect, trailing: CGRect?) {
      self.leading = leading
      self.trailing = trailing
    }
  }

  public static func topMargin(safeTop: CGFloat) -> CGFloat {
    max(inset, safeTop + belowStatus)
  }

  public static func bottomMargin(safeBottom: CGFloat) -> CGFloat {
    max(inset, safeBottom - intoHomeIndicator)
  }

  public static func sidebarFrame(screen: CGSize, insets: EdgeInsets) -> CGRect {
    let top = topMargin(safeTop: insets.top)
    return CGRect(
      x: inset + insets.leading,
      y: top,
      width: sidebarWidth,
      height: max(screen.height - top - bottomMargin(safeBottom: insets.bottom), 0)
    )
  }

  public static func cardArea(screen: CGSize, insets: EdgeInsets, sidebarShown: Bool, split: Bool) -> CGRect {
    let top = topMargin(safeTop: insets.top)
    let hiddenSplit = !sidebarShown && split
    let left: CGFloat
    if sidebarShown {
      left = inset + sidebarWidth + inset + insets.leading
    } else if hiddenSplit {
      left = hiddenSplitInset + insets.leading
    } else {
      left = inset + insets.leading
    }
    let right = hiddenSplit ? hiddenSplitInset + insets.trailing : inset + insets.trailing
    return CGRect(
      x: left,
      y: top,
      width: max(screen.width - left - right, 0),
      height: max(screen.height - top - bottomMargin(safeBottom: insets.bottom), 0)
    )
  }

  public static func panes(in area: CGRect, split: Bool) -> Panes {
    guard split else { return Panes(leading: area, trailing: nil) }
    let width = max((area.width - paneGap) / 2, 0)
    let leading = CGRect(x: area.minX, y: area.minY, width: width, height: area.height)
    let trailing = CGRect(x: area.minX + width + paneGap, y: area.minY, width: width, height: area.height)
    return Panes(leading: leading, trailing: trailing)
  }

  public static func dropTarget(in area: CGRect) -> CGRect {
    CGRect(x: area.midX, y: area.minY, width: area.width / 2, height: area.height)
  }

  public static func railHeight(items: Int) -> CGFloat {
    guard items > 0 else { return 0 }
    return CGFloat(items) * railItem + CGFloat(items - 1) * railGap + 2 * railPadding
  }

  public static func railSlots(height: CGFloat) -> Int {
    let usable = height - 2 * railPadding
    guard usable >= railItem else { return 0 }
    return Int(((usable + railGap) / (railItem + railGap)).rounded(.down))
  }

  public static func tabSlots(height: CGFloat) -> Int {
    max(railSlots(height: height) - 2, 0)
  }

  public static func tabRailFrame(screen: CGSize, insets: EdgeInsets, tabCount: Int) -> CGRect {
    railFrame(x: inset + insets.leading, screen: screen, insets: insets, items: tabCount + 2)
  }

  public static func toolRailFrame(screen: CGSize, insets: EdgeInsets) -> CGRect {
    railFrame(x: screen.width - insets.trailing - inset - railWidth, screen: screen, insets: insets, items: toolCount)
  }

  public static func railIndex(at y: CGFloat, count: Int) -> Int? {
    guard count > 0 else { return nil }
    let index = Int((y / (railItem + railGap)).rounded(.down))
    return min(max(index, 0), count - 1)
  }

  public static func shownTabs<ID: Equatable>(_ tabs: [ID], selected: ID?, slots: Int) -> [ID] {
    guard slots > 0 else { return [] }
    guard tabs.count > slots else { return tabs }
    let at = selected.flatMap { tabs.firstIndex(of: $0) } ?? 0
    let start = min(max(at - slots / 2, 0), tabs.count - slots)
    return Array(tabs[start..<(start + slots)])
  }

  private static func railFrame(x: CGFloat, screen: CGSize, insets: EdgeInsets, items: Int) -> CGRect {
    let top = topMargin(safeTop: insets.top)
    let available = max(screen.height - top - bottomMargin(safeBottom: insets.bottom), 0)
    let height = min(railHeight(items: items), available)
    return CGRect(x: x, y: top + (available - height) / 2, width: railWidth, height: height)
  }
}

nonisolated public enum PadInk {
  public static func field(dark: Bool) -> Color {
    Color.white.opacity(dark ? 0.12 : 0.55)
  }

  public static func rowSelected(dark: Bool) -> Color {
    Color.white.opacity(dark ? 0.2 : 0.85)
  }

  public static func rowShadow(dark: Bool) -> Color {
    Color.black.opacity(dark ? 0.35 : 0.12)
  }

  public static func track(dark: Bool) -> Color {
    Color.black.opacity(dark ? 0.3 : 0.08)
  }

  public static func segmentSelected(dark: Bool) -> Color {
    Color.white.opacity(dark ? 0.26 : 0.95)
  }

  public static func toggled(dark: Bool) -> Color {
    Color.white.opacity(dark ? 0.3 : 0.7)
  }

  public static func pill(highlighted: Bool, dark: Bool) -> Color {
    highlighted ? Color.white.opacity(dark ? 0.9 : 1) : Color.white.opacity(dark ? 0.16 : 0.6)
  }

  public static func dropFill(dark: Bool) -> Color {
    Color.white.opacity(dark ? 0.12 : 0.22)
  }

  public static func focusRing(look: SpaceLook, dark: Bool) -> Color {
    RGBA(SpaceInk.accent(for: look, dark: dark).ink).color
  }
}

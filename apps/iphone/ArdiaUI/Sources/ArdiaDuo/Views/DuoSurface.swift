#if canImport(UIKit)
import ArdiaDesign
import ArdiaShell
import SwiftUI
import UIKit

nonisolated public enum DuoEntry: Hashable, Sendable {
  case start
  case browsing
  case deck
}

public struct DuoSurface<Phone: View>: View {
  let entry: DuoEntry
  let phone: Phone
  @Environment(\.screenLayout) private var layout
  @Environment(\.screenSpace) private var space

  public init(_ entry: DuoEntry, @ViewBuilder phone: () -> Phone) {
    self.entry = entry
    self.phone = phone()
  }

  private var usesPad: Bool {
    layout == .wide && space.hinge == .none && UIDevice.current.userInterfaceIdiom == .pad
  }

  public var body: some View {
    if usesPad {
      PadBrowsing(entry: entry)
    } else if layout.isDuo && entry != .start {
      DuoBrowsing(entry: entry)
    } else {
      phone
        .overlay {
          if entry == .browsing, let rail = TabRail.frame(space: space, layout: layout) {
            DuoTabRail(frame: rail)
          }
        }
    }
  }
}
#endif

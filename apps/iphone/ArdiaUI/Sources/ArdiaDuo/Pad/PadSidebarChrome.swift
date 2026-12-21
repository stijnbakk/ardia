#if canImport(UIKit)
import ArdiaDesign
import ArdiaShell
import ArdiaWeb
import SwiftUI
import UIKit

enum PadCopy {
  static let search = "Search or enter address"
  static let openBeside = "Open Beside"
  static let openSplit = "Open in Split View"
  static let closeSplit = "Close Split View"
  static let splitView = "Split View"
  static let hideSidebar = "Hide Sidebar"
  static let showSidebar = "Show Sidebar"
  static let pageMenu = "Page Menu"
  static let allSpaces = "All Spaces"
}

struct PadToolButton: View {
  let label: String
  let symbol: String
  var enabled = true
  var isOn = false
  let action: () -> Void
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    Button(action: action) {
      Image(systemName: symbol)
        .font(.system(size: PadMetrics.toolGlyph, weight: .medium))
        .foregroundStyle(enabled ? SemanticColor.text.scheme.style : SemanticColor.supporting.scheme.style)
        .frame(width: PadMetrics.control, height: PadMetrics.control)
        .background {
          if isOn {
            RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
              .fill(PadInk.toggled(dark: scheme == .dark))
          }
        }
        .contentShape(.rect)
    }
    .buttonStyle(.ardiaGlyphOnGlass)
    .disabled(!enabled)
    .accessibilityLabel(label)
    .accessibilityAddTraits(isOn ? .isSelected : [])
  }
}

struct PadSidebarHeader: View {
  let core: CoreTab?
  let session: WebSession
  let isSplit: Bool
  let hide: () -> Void
  let split: () -> Void

  var body: some View {
    let tab = core.map { session.tab(for: $0) }
    let page = tab?.state
    HStack(spacing: 0) {
      PadToolButton(label: PadCopy.hideSidebar, symbol: "sidebar.left", action: hide)
      Spacer(minLength: 0)
      PadToolButton(label: "Back", symbol: "chevron.left", enabled: page?.canGoBack ?? false) { tab?.goBack() }
      PadToolButton(label: "Forward", symbol: "chevron.right", enabled: page?.canGoForward ?? false) { tab?.goForward() }
      if page?.isLoading == true {
        PadToolButton(label: "Stop Loading", symbol: "xmark") { tab?.stopLoading() }
      } else {
        PadToolButton(label: "Reload", symbol: "arrow.clockwise", enabled: tab != nil) { tab?.reload() }
      }
      PadToolButton(label: PadCopy.splitView, symbol: "rectangle.split.2x1", enabled: core != nil, isOn: isSplit, action: split)
    }
    .frame(height: PadMetrics.control)
    .padding(.horizontal, PadMetrics.sidebarPadding)
  }
}

struct PadSpaceSegments: View {
  let spaces: [SpaceEntry]
  let currentID: String?
  let select: (SpaceEntry) -> Void
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    let scrolls = spaces.count > PadMetrics.segmentsFixed
    let track = RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
    Group {
      if scrolls {
        ScrollView(.horizontal) { row(fixed: PadMetrics.segmentWidth) }
          .scrollIndicators(.hidden)
      } else {
        row(fixed: nil)
      }
    }
    .padding(PadMetrics.trackInset)
    .background(PadInk.track(dark: scheme == .dark), in: track)
  }

  private func row(fixed: CGFloat?) -> some View {
    HStack(spacing: PadMetrics.trackInset) {
      ForEach(spaces) { space in segment(space, fixed: fixed) }
    }
  }

  private func segment(_ space: SpaceEntry, fixed: CGFloat?) -> some View {
    let selected = space.id == currentID
    return Button {
      select(space)
    } label: {
      HStack(spacing: Spacing.micro) {
        if let emoji = space.emoji {
          Text(emoji)
        } else if let symbol = space.symbol {
          Image(systemName: symbol)
        }
        Text(space.name).textRole(.caption).lineLimit(1)
      }
      .foregroundStyle(SemanticColor.text.scheme.style)
      .frame(minWidth: fixed, maxWidth: fixed ?? .infinity)
      .frame(height: PadMetrics.segmentHeight)
      .padding(.horizontal, Spacing.micro)
      .background {
        if selected {
          RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
            .fill(PadInk.segmentSelected(dark: scheme == .dark))
            .shadow(color: PadInk.rowShadow(dark: scheme == .dark), radius: Spacing.hairline, y: Spacing.micro)
        }
      }
      .contentShape(.rect)
    }
    .buttonStyle(.ardiaRow)
    .accessibilityLabel(space.name)
    .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
  }
}

struct PadTabDrag: ViewModifier {
  let id: String
  let enabled: Bool

  @ViewBuilder
  func body(content: Content) -> some View {
    if enabled {
      content.onDrag {
        PadLayoutState.shared.beginTabDrag()
        return NSItemProvider(object: id as NSString)
      }
    } else {
      content
    }
  }
}

enum PadNavigation {
  static func editAddress(model: AppModel, session: WebSession) {
    guard let selected = model.selectedTab, selected.hasPage else {
      model.send(.openSearch(SearchSession(anchor: nil, incognito: model.isIncognito)))
      return
    }
    let url = session.existingTab(selected.id)?.state.url?.absoluteString ?? selected.url
    model.send(.openSearch(SearchSession(anchor: .address, query: url, incognito: selected.isPrivate)))
  }
}
#endif

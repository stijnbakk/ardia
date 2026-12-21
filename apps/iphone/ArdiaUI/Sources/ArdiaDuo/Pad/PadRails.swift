#if canImport(UIKit)
import ArdiaDesign
import ArdiaShell
import ArdiaWeb
import SwiftUI

struct PadTabRail: View {
  let frame: CGRect
  let tabs: [CoreTab]
  let selectedID: String?
  let incognito: Bool
  let showSidebar: () -> Void
  let select: (CoreTab) -> Void
  let close: (CoreTab) -> Void
  let newTab: () -> Void
  @Environment(AppModel.self) private var model
  @Environment(\.glassClarity) private var clarity
  @Environment(\.colorScheme) private var scheme
  @State private var scrubbing = false
  @State private var scrubIndex: Int?

  var body: some View {
    VStack(spacing: PadMetrics.railGap) {
      PadToolButton(label: PadCopy.showSidebar, symbol: "sidebar.left", action: showSidebar)
      tabStack
      PadToolButton(label: DuoTabTitle.newTab, symbol: "plus", action: newTab)
    }
    .padding(.vertical, PadMetrics.railPadding)
    .frame(width: PadMetrics.railWidth, height: frame.height)
    .clarityGlass(GlassTokens.glass(clarity: clarity, interactive: true, tint: nil, incognito: incognito), clarity: clarity, in: .capsule)
    .incognitoGlassScheme(incognito)
    .placed(frame)
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Tabs")
  }

  private var tabStack: some View {
    VStack(spacing: PadMetrics.railGap) {
      ForEach(tabs) { tab in glyph(tab) }
    }
    .frame(width: PadMetrics.railWidth)
    .contentShape(.rect)
    .gesture(scrub)
    .overlay(alignment: .topLeading) {
      pills
        .offset(x: PadMetrics.railWidth + PadMetrics.pillGap)
    }
  }

  private func glyph(_ tab: CoreTab) -> some View {
    let selected = tab.id == selectedID
    return Group {
      if tab.isPrivate {
        IncognitoEyes(size: IncognitoEyes.Size.pill)
      } else {
        Favicon(image: nil, pageURL: tab.url, size: TabRail.glyph)
      }
    }
    .frame(width: PadMetrics.railItem, height: PadMetrics.railItem)
    .background(Circle().fill(selected ? PadInk.toggled(dark: scheme == .dark) : Color.clear))
    .contentShape(.circle)
    .accessibilityElement()
    .accessibilityLabel(DuoTabTitle.title(tab))
    .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    .accessibilityAction { select(tab) }
    .accessibilityAction(named: "Close Tab") { close(tab) }
  }

  private var pills: some View {
    VStack(alignment: .leading, spacing: PadMetrics.railGap) {
      ForEach(Array(tabs.enumerated()), id: \.element.id) { index, tab in
        Text(DuoTabTitle.title(tab))
          .textRole(.label)
          .lineLimit(1)
          .foregroundStyle(SemanticColor.text.scheme.style)
          .padding(.horizontal, PadMetrics.pillPadding)
          .frame(maxWidth: PadMetrics.pillMaxWidth, minHeight: PadMetrics.railItem, alignment: .leading)
          .background(PadInk.pill(highlighted: index == scrubIndex, dark: scheme == .dark), in: .rect(cornerRadius: Radius.control, style: .continuous))
          .scaleEffect(index == scrubIndex ? PadMetrics.scrubScale : 1, anchor: .leading)
      }
    }
    .opacity(scrubbing ? 1 : 0)
    .allowsHitTesting(false)
    .animation(Motion.fade, value: scrubIndex)
    .accessibilityHidden(true)
  }

  private var scrub: some Gesture {
    DragGesture(minimumDistance: 0, coordinateSpace: .local)
      .onChanged { value in
        guard let index = PadMetrics.railIndex(at: value.location.y, count: tabs.count) else { return }
        if !scrubbing {
          guard hypot(value.translation.width, value.translation.height) > PadMetrics.scrubTolerance else { return }
          scrubbing = true
          scrubIndex = index
          return
        }
        guard index != scrubIndex else { return }
        scrubIndex = index
        model.haptics.play(.selection)
      }
      .onEnded { value in
        let index = scrubbing ? scrubIndex : PadMetrics.railIndex(at: value.startLocation.y, count: tabs.count)
        scrubbing = false
        scrubIndex = nil
        guard let index, tabs.indices.contains(index) else { return }
        select(tabs[index])
      }
  }
}

struct PadToolRail: View {
  let frame: CGRect
  let incognito: Bool
  let hasPage: Bool
  let canGoBack: Bool
  let isSplit: Bool
  let search: () -> Void
  let back: () -> Void
  let toggleSplit: () -> Void
  @Environment(AppModel.self) private var model
  @Environment(\.glassClarity) private var clarity

  var body: some View {
    VStack(spacing: PadMetrics.railGap) {
      PadToolButton(label: PadCopy.search, symbol: "magnifyingglass", action: search)
      PadToolButton(label: "Back", symbol: "chevron.left", enabled: canGoBack, action: back)
      PadToolButton(label: PadCopy.splitView, symbol: "rectangle.split.2x1", enabled: hasPage, isOn: isSplit, action: toggleSplit)
      PadToolButton(label: PadCopy.pageMenu, symbol: "ellipsis", enabled: hasPage) {
        model.present(.pageMenu, from: .pageMenu)
      }
      .presentationSource(.pageMenu)
    }
    .padding(.vertical, PadMetrics.railPadding)
    .frame(width: PadMetrics.railWidth, height: frame.height)
    .clarityGlass(GlassTokens.glass(clarity: clarity, interactive: true, tint: nil, incognito: incognito), clarity: clarity, in: .capsule)
    .incognitoGlassScheme(incognito)
    .placed(frame)
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Page tools")
  }
}
#endif

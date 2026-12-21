#if canImport(UIKit)
import ArdiaDesign
import ArdiaShell
import ArdiaWeb
import SwiftUI
import UIKit

struct PadBrowsing: View {
  let entry: DuoEntry
  @Environment(AppModel.self) private var model
  @Environment(\.spaceDirectory) private var spaces
  @Environment(\.spacesOverview) private var spacesOverview
  @Environment(\.colorScheme) private var scheme
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var layout = PadLayoutState.shared
  @State private var liveOwner = UUID()
  private let session = WebSession.shared

  var body: some View {
    GeometryReader { proxy in
      let insets = proxy.safeAreaInsets
      let screen = CGSize(width: proxy.size.width + insets.leading + insets.trailing, height: proxy.size.height + insets.top + insets.bottom)
      let shown = layout.sidebarShown
      let area = PadMetrics.cardArea(screen: screen, insets: insets, sidebarShown: shown, split: layout.isSplit)
      let panes = PadMetrics.panes(in: area, split: layout.isSplit)
      let focusedFrame = layout.isSplit && layout.focusOnRight ? (panes.trailing ?? panes.leading) : panes.leading
      let companionFrame = panes.trailing.map { layout.focusOnRight ? panes.leading : $0 }
      let bottomInset = max(area.maxY - (screen.height - insets.bottom), 0)
      let tabs = listedTabs
      let byID = Dictionary(tabs.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
      let leftRail = PadMetrics.tabRailFrame(screen: screen, insets: insets, tabCount: tabs.count)
      let railTabs = PadMetrics.shownTabs(tabs.map(\.id), selected: focusedCore?.id, slots: PadMetrics.tabSlots(height: leftRail.height))
        .compactMap { byID[$0] }
      let rightRail = PadMetrics.toolRailFrame(screen: screen, insets: insets)
      let sidebar = PadMetrics.sidebarFrame(screen: screen, insets: insets)
      ZStack(alignment: .topLeading) {
        SpaceGradient(look: model.spaceLook, incognito: incognito, dark: scheme == .dark)
        cards(panes: panes, bottomInset: bottomInset)
        if let peek = session.peek {
          if let focusedCore, peek.sourceID == focusedCore.id {
            peekStage(peek, frame: focusedFrame, bottomInset: bottomInset)
          } else if let companionCore, let companionFrame, peek.sourceID == companionCore.id {
            peekStage(peek, frame: companionFrame, bottomInset: bottomInset)
          }
        }
        zapBar(frame: focusedFrame, bottomInset: bottomInset)
        if layout.isDraggingTab {
          PadDropTarget(frame: PadMetrics.dropTarget(in: area), look: model.spaceLook, onDrop: dropBeside, onHover: layout.keepTabDragAlive, onExit: layout.endTabDrag)
        }
        PadTabRail(
          frame: leftRail,
          tabs: railTabs,
          selectedID: focusedCore?.id,
          incognito: incognito,
          showSidebar: { setSidebar(true) },
          select: select,
          close: closeTab,
          newTab: openSearch
        )
        .opacity(shown ? 0 : 1)
        .allowsHitTesting(!shown)
        .accessibilityHidden(shown)
        PadToolRail(
          frame: rightRail,
          incognito: incognito,
          hasPage: focusedCore != nil,
          canGoBack: focusedPage?.canGoBack ?? false,
          isSplit: layout.isSplit,
          search: { PadNavigation.editAddress(model: model, session: session) },
          back: { shownPage?.goBack() },
          toggleSplit: toggleSplit
        )
        .opacity(shown ? 0 : 1)
        .allowsHitTesting(!shown)
        .accessibilityHidden(shown)
        sidebarView(sidebar, shown: shown)
        summary(screen: screen, insets: insets)
        if let focusedCore {
          DuoHandoff(core: focusedCore, session: session)
        }
        if layout.showsSpaces, let spacesOverview {
          spacesOverview { setSpaces(false) }
            .placed(CGRect(origin: .zero, size: screen))
            .transition(.opacity.combined(with: .scale(scale: PadMetrics.spacesRestScale)))
            .zIndex(6)
        }
      }
      .animation(Motion.layout.animation(reduceMotion: reduceMotion), value: layout.showsSpaces)
      .animation(Motion.layout.animation(reduceMotion: reduceMotion), value: shown)
      .animation(Motion.layout.animation(reduceMotion: reduceMotion), value: layout.isSplit)
      .animation(.smooth(duration: 0.5), value: shownPage?.state.summary == nil)
      .frame(width: screen.width, height: screen.height, alignment: .topLeading)
      .incognitoGlassScheme(incognito)
      .ignoresSafeArea()
      .modifier(PadDragSessionObserver())
    }
    .ignoresSafeArea(.keyboard)
    .onAppear {
      session.attach(model)
      arrive()
    }
    .onChange(of: model.tabs, initial: true) { _, tabs in session.sync(with: tabs) }
    .onChange(of: model.tabs) { previous, current in endSplitIfFocusClosed(previous: previous, current: current) }
    .onChange(of: model.selectedTab?.id) { previous, selected in
      if let previous { session.existingTab(previous)?.finishElementZap() }
      layout.settleSelection(previous: previous, selected: selected, model: model, session: session)
    }
    .onChange(of: model.selectedTab?.id, initial: true) { _, _ in
      if let selected = model.selectedTab, selected.hasPage { _ = session.show(selected, owner: liveOwner) }
    }
    .onChange(of: session.companionTabID) { _, id in
      if id == nil { layout.companionCleared() }
    }
    .onChange(of: layout.splitRequests) { _, _ in toggleSplit() }
    .onChange(of: model.shell.search != nil) { _, searching in
      if !searching { layout.searchEnded() }
    }
    .onChange(of: focusedCore?.id) { _, id in
      if let peek = session.peek, peek.sourceID != id { session.closePeek() }
    }
    .onChange(of: scenePhase) { _, phase in
      if phase == .background { session.sceneDidEnterBackground() }
    }
    .onReceive(NotificationCenter.default.publisher(for: UIApplication.didReceiveMemoryWarningNotification)) { _ in
      session.didReceiveMemoryWarning()
    }
    .onDisappear {
      shownPage?.finishElementZap()
      session.parkLive(owner: liveOwner)
    }
  }

  private var incognito: Bool { model.selectedTab?.isPrivate ?? model.isIncognito }

  private var focusedCore: CoreTab? {
    guard model.shell.surface != .start, let tab = model.selectedTab, tab.hasPage else { return nil }
    return tab
  }

  private var focusedPage: PageState? { focusedCore.flatMap { session.existingTab($0.id)?.state } }

  private var shownPage: WebTab? { focusedCore.flatMap { session.existingTab($0.id) } }

  private var companionCore: CoreTab? {
    guard layout.isSplit, let id = session.companionTabID else { return nil }
    return model.tabs.tabs.first { $0.id == id }
  }

  private var listedTabs: [CoreTab] {
    if let spaces { return spaces.tabs(in: model.tabs, incognito: incognito) }
    return model.tabs.tabs.filter { $0.isPrivate == incognito }
  }

  @ViewBuilder
  private func cards(panes: PadMetrics.Panes, bottomInset: CGFloat) -> some View {
    if let trailing = panes.trailing, let companion = companionCore {
      let focusedOnRight = layout.focusOnRight
      padCard(focusedOnRight ? companion : focusedCore, frame: panes.leading, focused: !focusedOnRight, bottomInset: bottomInset)
      padCard(focusedOnRight ? focusedCore : companion, frame: trailing, focused: focusedOnRight, bottomInset: bottomInset)
    } else {
      padCard(focusedCore, frame: panes.leading, focused: true, bottomInset: bottomInset)
    }
  }

  @ViewBuilder
  private func padCard(_ core: CoreTab?, frame: CGRect, focused: Bool, bottomInset: CGFloat) -> some View {
    let splitting = layout.isSplit
    if let core {
      DuoPageCard(core: core, session: session, edge: PadMetrics.pageEdge, bottomInset: bottomInset, topInset: 0)
        .id(core.id)
        .overlay {
          if splitting && focused {
            RoundedRectangle(cornerRadius: PadMetrics.pageRadius, style: .continuous)
              .strokeBorder(PadInk.focusRing(look: model.spaceLook, dark: scheme == .dark), lineWidth: PadMetrics.focusRingWidth)
              .allowsHitTesting(false)
          }
        }
        .simultaneousGesture(
          TapGesture().onEnded {
            if splitting && !focused { layout.focus(core, model: model, session: session) }
          }
        )
        .placed(frame)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(DuoTabTitle.title(core))
        .accessibilityAddTraits(splitting && focused ? .isSelected : [])
    } else {
      PadEmptyCard(incognito: incognito, search: openSearch)
        .placed(frame)
    }
  }

  private func sidebarView(_ frame: CGRect, shown: Bool) -> some View {
    DuoSidebar(variant: .docked, close: {}, hideSidebar: { setSidebar(false) })
      .placed(frame)
      .offset(x: shown || reduceMotion ? 0 : -frame.maxX)
      .simultaneousGesture(MagnifyGesture().onEnded { value in
        if value.magnification > PadMetrics.spacesPinch { setSpaces(true) }
      })
      .opacity(shown ? 1 : 0)
      .allowsHitTesting(shown)
      .accessibilityHidden(!shown)
  }

  private func peekStage(_ peek: PagePeek, frame: CGRect, bottomInset: CGFloat) -> some View {
    let margin = PeekMetrics.duoMargin
    return PeekStage(
      peek: peek,
      session: session,
      region: frame,
      card: PeekMetrics.cardFrame(region: frame, insets: EdgeInsets(top: 0, leading: 0, bottom: bottomInset, trailing: 0), margin: margin),
      corner: PeekMetrics.corner(outer: PadMetrics.pageRadius, margin: margin),
      tabCorner: PadMetrics.pageRadius,
      tabTopInset: 0,
      tabBottomInset: 0
    )
    .id(peek.id)
  }

  private func zapBar(frame: CGRect, bottomInset: CGFloat) -> some View {
    let tab = shownPage
    let zapping = tab?.state.isZapping ?? false
    return ZStack(alignment: .bottom) {
      if let tab, zapping {
        ElementZapBar(tab: tab, maxWidth: max(frame.width - Spacing.page * 2, 0))
          .padding(.bottom, bottomInset + Spacing.small)
          .transition(.opacity.combined(with: .offset(y: Spacing.medium)))
      }
    }
    .frame(width: max(frame.width, 0), height: max(frame.height, 0), alignment: .bottom)
    .position(x: frame.midX, y: frame.midY)
    .animation(Motion.layout.animation(reduceMotion: reduceMotion), value: zapping)
  }

  @ViewBuilder
  private func summary(screen: CGSize, insets: EdgeInsets) -> some View {
    if let tab = shownPage, let summary = tab.state.summary {
      let page = tab.state
      SummaryStage(
        phase: summary, title: page.title, host: page.barHost, isPrivate: page.isPrivate,
        snapshot: page.summarySnapshot, look: model.spaceLook,
        share: { text in TextShare.present(text) },
        close: { withAnimation(.smooth(duration: 0.45)) { tab.closeSummary() } }
      )
      .safeAreaPadding(insets)
      .placed(CGRect(origin: .zero, size: screen))
      .transition(.opacity.combined(with: .scale(scale: 0.96)))
      .zIndex(5)
    }
  }

  private func arrive() {
    guard entry == .deck else { return }
    layout.setSidebar(true)
    if DuoSidebarState.handsDeckBack(surface: model.shell.surface, selected: model.selectedTab) {
      model.send(.closeDeck(selectedHasPage: true))
    }
  }

  private func setSidebar(_ shown: Bool) {
    if DuoSidebarState.leavesDeck(hiding: !shown, surface: model.shell.surface, selected: model.selectedTab) {
      model.send(.closeDeck(selectedHasPage: false))
    }
    layout.setSidebar(shown)
  }

  private func select(_ tab: CoreTab) {
    model.haptics.play(.selection)
    layout.focus(tab, model: model, session: session)
  }

  private func closeTab(_ tab: CoreTab) {
    layout.close(tab.id, model: model, session: session)
  }

  private func setSpaces(_ shown: Bool) {
    guard spacesOverview != nil || !shown else { return }
    if shown { model.haptics.play(.selection) }
    layout.setSpaces(shown)
  }

  private func toggleSplit() {
    layout.toggleSplit(focused: focusedCore, listed: listedTabs, model: model, session: session, incognito: incognito)
  }

  private func dropBeside(_ id: String) {
    layout.openBeside(id, model: model, session: session)
  }

  private func openSearch() {
    model.send(.openSearch(SearchSession(anchor: nil, incognito: incognito)))
  }

  private func endSplitIfFocusClosed(previous: CoreTabsSnapshot, current: CoreTabsSnapshot) {
    guard layout.isSplit, let focusedBefore = previous.selected?.id else { return }
    if !current.tabs.contains(where: { $0.id == focusedBefore }) {
      layout.endSplit(session: session)
    }
  }
}

private struct PadDragSessionObserver: ViewModifier {
  @ViewBuilder
  func body(content: Content) -> some View {
    if #available(iOS 27.0, *) {
      content.onDragSessionUpdated { session in
        switch session.phase {
        case .ended, .dataTransferCompleted: PadLayoutState.shared.endTabDrag()
        default: break
        }
      }
    } else {
      content
    }
  }
}

private struct PadDropTarget: View {
  let frame: CGRect
  let look: SpaceLook
  let onDrop: (String) -> Void
  let onHover: () -> Void
  let onExit: () -> Void
  @Environment(\.colorScheme) private var scheme
  @State private var hovering = false

  var body: some View {
    let dark = scheme == .dark
    let shape = RoundedRectangle(cornerRadius: PadMetrics.pageRadius, style: .continuous)
    shape
      .fill(PadInk.dropFill(dark: dark))
      .overlay {
        shape.strokeBorder(PadInk.focusRing(look: look, dark: dark), lineWidth: PadMetrics.dropRingWidth)
      }
      .overlay {
        Label(PadCopy.openBeside, systemImage: "rectangle.split.2x1")
          .textRole(.label)
          .foregroundStyle(SemanticColor.text.scheme.style)
      }
      .opacity(hovering ? 1 : 0.85)
      .placed(frame)
      .dropDestination(for: String.self) { items, _ in
        guard let id = items.first else { return false }
        onDrop(id)
        return true
      } isTargeted: { targeted in
        if targeted {
          hovering = true
          onHover()
        } else if hovering {
          hovering = false
          onExit()
        }
      }
      .accessibilityLabel(PadCopy.openBeside)
  }
}

private struct PadEmptyCard: View {
  let incognito: Bool
  let search: () -> Void
  @Environment(\.glassClarity) private var clarity

  var body: some View {
    ZStack {
      RoundedRectangle(cornerRadius: PadMetrics.pageRadius, style: .continuous)
        .fill(ColorRoles.canvasSurface.color)
      Button(action: search) {
        Label(PadCopy.search, systemImage: "magnifyingglass")
          .textRole(.label)
          .foregroundStyle(SemanticColor.text.scheme.style)
          .padding(.horizontal, PadMetrics.emptyPadding)
          .frame(height: PadMetrics.emptyHeight)
          .contentShape(.capsule)
      }
      .buttonStyle(.ardiaGlyphOnGlass)
      .clarityGlass(GlassTokens.glass(clarity: clarity, interactive: true, tint: nil, incognito: incognito), clarity: clarity, in: .capsule)
    }
    .incognitoGlassScheme(incognito)
  }
}
#endif

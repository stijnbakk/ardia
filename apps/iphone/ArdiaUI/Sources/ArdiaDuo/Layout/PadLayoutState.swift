#if canImport(UIKit)
import ArdiaDesign
import ArdiaShell
import ArdiaWeb
import Foundation
import Observation

nonisolated public enum PadSplitRules {
  public static func companion(in listed: [CoreTab], focused: String?) -> CoreTab? {
    let anchor = listed.firstIndex { $0.id == focused } ?? 0
    let others = listed.enumerated().filter { $0.element.id != focused }
    return others.max { lhs, rhs in
      if lhs.element.lastActiveMs != rhs.element.lastActiveMs {
        return lhs.element.lastActiveMs < rhs.element.lastActiveMs
      }
      return abs(lhs.offset - anchor) > abs(rhs.offset - anchor)
    }?.element
  }
}

@Observable
public final class PadLayoutState {
  public static let shared = PadLayoutState()

  public private(set) var sidebarShown = true
  public private(set) var isSplit = false
  public private(set) var focusOnRight = false
  public private(set) var isDraggingTab = false
  public private(set) var showsSpaces = false
  public private(set) var splitRequests = 0
  @ObservationIgnored private var dragWatchdog: Task<Void, Never>?
  @ObservationIgnored private var pendingSplit: PendingSplit?
  @ObservationIgnored private var pendingExpiry: Task<Void, Never>?

  private struct PendingSplit {
    let from: String
    let known: Set<String>
  }

  public init() {}

  public func setSidebar(_ shown: Bool) {
    sidebarShown = shown
  }

  public func toggleSidebar() {
    sidebarShown.toggle()
  }

  public func setSpaces(_ shown: Bool) {
    showsSpaces = shown
  }

  public func requestSplitToggle() {
    splitRequests &+= 1
  }

  public func beginTabDrag() {
    isDraggingTab = true
    armDragWatchdog()
  }

  public func keepTabDragAlive() {
    guard isDraggingTab else { return }
    armDragWatchdog()
  }

  public func endTabDrag() {
    dragWatchdog?.cancel()
    dragWatchdog = nil
    isDraggingTab = false
  }

  private func armDragWatchdog() {
    dragWatchdog?.cancel()
    dragWatchdog = Task { [weak self] in
      try? await Task.sleep(for: PadMetrics.dragSafetyTimeout)
      guard !Task.isCancelled else { return }
      self?.endTabDrag()
    }
  }

  public func focus(_ tab: CoreTab, model: AppModel, session: WebSession) {
    let focused = model.selectedTab
    if isSplit, let focused, tab.id == session.companionTabID {
      session.showCompanion(focused)
      focusOnRight.toggle()
      _ = model.selectTab(id: tab.id)
      return
    }
    guard tab.id == focused?.id else {
      _ = model.selectTab(id: tab.id)
      return
    }
    if model.shell.surface != .browsing {
      model.send(.showSelectedTab(hasPage: tab.hasPage))
    }
  }

  public func split(with tab: CoreTab, session: WebSession) {
    session.showCompanion(tab)
    isSplit = true
    focusOnRight = false
  }

  public func endSplit(session: WebSession) {
    session.clearCompanion()
    companionCleared()
  }

  public func companionCleared() {
    isSplit = false
    focusOnRight = false
    pendingSplit = nil
    pendingExpiry?.cancel()
  }

  public func toggleSplit(focused: CoreTab?, listed: [CoreTab], model: AppModel, session: WebSession, incognito: Bool) {
    if isSplit {
      endSplit(session: session)
      return
    }
    guard let focused else {
      model.send(.openSearch(SearchSession(anchor: nil, incognito: incognito)))
      return
    }
    if let companion = PadSplitRules.companion(in: listed, focused: focused.id) {
      split(with: companion, session: session)
      return
    }
    pendingSplit = PendingSplit(from: focused.id, known: Set(model.tabs.tabs.map(\.id)))
    pendingExpiry?.cancel()
    model.send(.openSearch(SearchSession(anchor: nil, incognito: incognito)))
  }

  public func searchEnded() {
    guard pendingSplit != nil else { return }
    pendingExpiry?.cancel()
    pendingExpiry = Task { [weak self] in
      try? await Task.sleep(for: .milliseconds(600))
      guard !Task.isCancelled else { return }
      self?.pendingSplit = nil
    }
  }

  public func openBeside(_ id: String, model: AppModel, session: WebSession) {
    endTabDrag()
    guard model.selectedTab?.id != id, let core = model.tabs.tabs.first(where: { $0.id == id }) else { return }
    split(with: core, session: session)
  }

  public func close(_ id: String, model: AppModel, session: WebSession) {
    if isSplit, id == session.companionTabID || id == model.selectedTab?.id {
      endSplit(session: session)
    }
    model.closeTab(id: id)
  }

  public func settleSelection(previous: String?, selected: String?, model: AppModel, session: WebSession) {
    endTabDrag()
    if let pending = pendingSplit, let selected, selected != pending.from, !pending.known.contains(selected) {
      pendingSplit = nil
      pendingExpiry?.cancel()
      if let core = model.tabs.tabs.first(where: { $0.id == pending.from }) {
        split(with: core, session: session)
        focusOnRight = true
      }
      return
    }
    guard isSplit, let selected, selected == session.companionTabID, let previous, previous != selected,
      let prior = model.tabs.tabs.first(where: { $0.id == previous })
    else { return }
    session.showCompanion(prior)
    focusOnRight.toggle()
  }
}
#endif

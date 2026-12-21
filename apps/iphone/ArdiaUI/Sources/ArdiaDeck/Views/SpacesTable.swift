#if os(iOS)
import ArdiaDesign
import ArdiaShell
import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

nonisolated struct SpacesTableDrag: Codable, Hashable, Transferable, Sendable {
  let tabID: String

  static var transferRepresentation: some TransferRepresentation {
    CodableRepresentation(contentType: .data)
  }
}

public struct SpacesTable: View {
  let close: () -> Void

  @Environment(DeckController.self) private var controller
  @Environment(AppModel.self) private var app
  @Environment(\.colorScheme) private var scheme
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var targetedSpaceID: String?

  public init(close: @escaping () -> Void) {
    self.close = close
  }

  public var body: some View {
    let snapshot = controller.deck.snapshot
    let look = snapshot.currentSpace?.look ?? app.spaceLook
    let columns = SpacesTableColumns.columns(snapshot: snapshot, fallbackLook: look)
    ZStack(alignment: .topTrailing) {
      SpaceGradient(look: look, incognito: false, dark: scheme == .dark).ignoresSafeArea()
      GeometryReader { proxy in
        board(columns: columns, size: proxy.size)
      }
      closeButton
    }
    .simultaneousGesture(
      MagnifyGesture().onEnded { value in
        if value.magnification < SpacesTableMetrics.pinchCloseScale { close() }
      }
    )
    .onAppear { controller.deck.refresh() }
  }

  private func board(columns: [SpacesTableColumn], size: CGSize) -> some View {
    let count = CGFloat(max(columns.count, 1))
    let available = size.width - 2 * SpacesTableMetrics.edgeInset
    let fitted = (available - SpacesTableMetrics.columnSpacing * (count - 1)) / count
    let single = SpacesTableColumns.showsSingleSpaceNote(snapshot: controller.deck.snapshot)
    let width = single
      ? min(max(fitted, SpacesTableMetrics.columnMinWidth), SpacesTableMetrics.singleColumnMaxWidth)
      : max(fitted, SpacesTableMetrics.columnMinWidth)
    return ScrollView(.horizontal) {
      HStack(alignment: .top, spacing: SpacesTableMetrics.columnSpacing) {
        ForEach(columns) { column in
          SpacesTableColumnView(
            column: column,
            width: width,
            selectedID: controller.deck.snapshot.selectedId,
            spaces: controller.deck.snapshot.spaces,
            thumbnails: controller.thumbnails,
            isTargeted: targetedSpaceID == column.space.id,
            dark: scheme == .dark,
            open: { tab in open(tab, in: column.space) },
            move: { tab, space in moveTab(id: tab.id, to: space) },
            onTarget: { targeted in
              if targeted {
                targetedSpaceID = column.space.id
              } else if targetedSpaceID == column.space.id {
                targetedSpaceID = nil
              }
            },
            onDrop: { id in moveTab(id: id, to: column.space) }
          )
        }
      }
      .padding(.horizontal, SpacesTableMetrics.edgeInset)
      .padding(.top, SpacesTableMetrics.topInset)
      .padding(.bottom, SpacesTableMetrics.edgeInset)
      .frame(minWidth: size.width, maxHeight: .infinity, alignment: .center)
    }
    .scrollIndicators(.hidden)
    .safeAreaInset(edge: .bottom) {
      if single {
        Text("Spaces come from Ardia on your Mac. Turn on Sync in Settings to see each space here.")
          .textRole(.supporting)
          .foregroundStyle(SemanticColor.supporting.scheme.style)
          .multilineTextAlignment(.center)
          .padding(SpacesTableMetrics.edgeInset)
          .frame(maxWidth: .infinity)
      }
    }
  }

  private var closeButton: some View {
    Button(action: close) {
      Image(systemName: "xmark")
        .textRole(.label)
        .foregroundStyle(SemanticColor.text.scheme.style)
        .frame(width: SpacesTableMetrics.closeCorner, height: SpacesTableMetrics.closeCorner)
        .clarityGlass(.regular.interactive(), in: .circle)
        .contentShape(.circle)
    }
    .buttonStyle(.ardiaGlyphOnGlass)
    .keyboardShortcut(.cancelAction)
    .accessibilityLabel("Close")
    .padding(SpacesTableMetrics.edgeInset)
  }

  private func open(_ tab: DeckTab, in space: DeckSpace) {
    let deck = controller.deck
    let real = deck.snapshot.spaces.contains { $0.id == space.id }
    if real, deck.snapshot.currentSpace?.id != space.id { deck.selectSpace(space) }
    guard deck.open(tab) else { return }
    close()
  }

  @discardableResult
  private func moveTab(id: String, to space: DeckSpace) -> Bool {
    let deck = controller.deck
    guard deck.snapshot.spaces.contains(where: { $0.id == space.id }) else { return false }
    guard let tab = deck.snapshot.tabs.first(where: { $0.id == id && !$0.isPrivate }) else { return false }
    withAnimation(Motion.layout.animation(reduceMotion: reduceMotion)) {
      deck.moveToSpace(tab, to: space)
    }
    return true
  }
}
#endif

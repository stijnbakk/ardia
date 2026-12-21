#if os(iOS)
import ArdiaDesign
import ArdiaShell
import SwiftUI

struct SpacesTableColumnView: View {
  let column: SpacesTableColumn
  let width: CGFloat
  let selectedID: String?
  let spaces: [DeckSpace]
  let thumbnails: TabThumbnails
  let isTargeted: Bool
  let dark: Bool
  let open: (DeckTab) -> Void
  let move: (DeckTab, DeckSpace) -> Void
  let onTarget: (Bool) -> Void
  let onDrop: (String) -> Bool

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: SpacesTableMetrics.columnCorner, style: .continuous)
    let cardWidth = (width - 2 * SpacesTableMetrics.panelPadding - SpacesTableMetrics.cardSpacing) / 2
    let grid = [
      GridItem(.fixed(cardWidth), spacing: SpacesTableMetrics.cardSpacing),
      GridItem(.fixed(cardWidth), spacing: SpacesTableMetrics.cardSpacing),
    ]
    VStack(alignment: .leading, spacing: SpacesTableMetrics.headerSpacing) {
      header
      ScrollView(.vertical) {
        LazyVGrid(columns: grid, alignment: .leading, spacing: SpacesTableMetrics.cardSpacing) {
          ForEach(column.tabs) { tab in
            SpacesTableCard(
              tab: tab,
              space: column.space,
              width: cardWidth,
              isSelected: tab.id == selectedID,
              otherSpaces: spaces.filter { $0.id != column.space.id },
              thumbnails: thumbnails,
              open: { open(tab) },
              move: { space in move(tab, space) }
            )
          }
        }
        .padding(.bottom, SpacesTableMetrics.panelPadding)
      }
      .scrollIndicators(.hidden)
    }
    .padding(SpacesTableMetrics.panelPadding)
    .frame(width: width)
    .frame(maxHeight: .infinity, alignment: .top)
    .background {
      SpaceGradient(look: column.space.look, incognito: false, dark: dark)
    }
    .clipShape(shape)
    .overlay {
      if isTargeted {
        shape.strokeBorder(SemanticColor.accent.color, lineWidth: SpacesTableMetrics.outlineWidth)
      }
    }
    .dropDestination(for: SpacesTableDrag.self) { items, _ in
      guard let item = items.first else { return false }
      return onDrop(item.tabID)
    } isTargeted: { targeted in
      onTarget(targeted)
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(column.space.name)
  }

  private var header: some View {
    HStack(spacing: SpacesTableMetrics.headerSpacing) {
      glyph
      Text(column.space.name)
        .textRole(.title)
        .fontWeight(.bold)
        .lineLimit(1)
    }
    .foregroundStyle(SemanticColor.text.scheme.style)
    .padding(.horizontal, SpacesTableMetrics.headerSpacing)
    .accessibilityAddTraits(.isHeader)
  }

  @ViewBuilder
  private var glyph: some View {
    if let emoji = column.space.emoji, !emoji.isEmpty {
      Text(emoji)
        .textRole(.title)
        .accessibilityHidden(true)
    } else if let symbol = column.space.symbol, !symbol.isEmpty {
      Image(systemName: symbol)
        .textRole(.title)
        .accessibilityHidden(true)
    }
  }
}

struct SpacesTableCard: View {
  let tab: DeckTab
  let space: DeckSpace
  let width: CGFloat
  let isSelected: Bool
  let otherSpaces: [DeckSpace]
  let thumbnails: TabThumbnails
  let open: () -> Void
  let move: (DeckSpace) -> Void

  @Environment(\.displayScale) private var displayScale

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: SpacesTableMetrics.cardCorner, style: .continuous)
    Button(action: open) {
      VStack(spacing: 0) {
        SpacesTableCardFace(tab: tab, thumbnails: thumbnails, width: width, pixelWidth: Int(width * displayScale))
        footer
      }
      .frame(width: width)
      .clipShape(shape)
      .overlay {
        if isSelected {
          shape.strokeBorder(SemanticColor.accent.color, lineWidth: SpacesTableMetrics.outlineWidth)
        }
      }
    }
    .buttonStyle(.ardiaFilled)
    .draggable(SpacesTableDrag(tabID: tab.id))
    .accessibilityLabel(tab.displayTitle)
    .accessibilityValue(space.name)
    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    .accessibilityActions {
      ForEach(otherSpaces) { other in
        Button("Move to \(other.name)") { move(other) }
      }
    }
  }

  private var footer: some View {
    HStack(spacing: Spacing.tight) {
      Favicon(image: nil, pageURL: tab.url, size: SpacesTableMetrics.footerFavicon)
      Text(tab.displayTitle)
        .textRole(.caption)
        .foregroundStyle(SpacesTableInk.footerText)
        .lineLimit(1)
        .truncationMode(.tail)
    }
    .padding(SpacesTableMetrics.footerPadding)
    .frame(width: width, alignment: .leading)
    .background(SpacesTableInk.footer)
  }
}

struct SpacesTableCardFace: View {
  let tab: DeckTab
  let thumbnails: TabThumbnails
  let width: CGFloat
  let pixelWidth: Int

  @State private var snapshot: CGImage?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  init(tab: DeckTab, thumbnails: TabThumbnails, width: CGFloat, pixelWidth: Int) {
    self.tab = tab
    self.thumbnails = thumbnails
    self.width = width
    self.pixelWidth = pixelWidth
    _snapshot = State(initialValue: tab.isPrivate ? nil : thumbnails.latest(tab.id))
  }

  var body: some View {
    ZStack {
      SpacesTableInk.placeholder
      if let snapshot {
        Image(decorative: snapshot, scale: 1)
          .resizable()
          .interpolation(.medium)
          .aspectRatio(contentMode: .fill)
          .transition(.opacity)
      } else {
        Favicon(image: nil, pageURL: tab.url, size: SpacesTableMetrics.placeholderFavicon)
      }
    }
    .frame(width: width, height: width * SpacesTableMetrics.faceAspect)
    .clipped()
    .task(id: tab.id) {
      guard !tab.isPrivate else { return }
      let image = await thumbnails.load(tab.id, maxPixel: pixelWidth)
      guard !Task.isCancelled, let image else { return }
      withAnimation(reduceMotion ? nil : Motion.fade) { snapshot = image }
    }
  }
}
#endif

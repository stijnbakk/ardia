import SwiftUI

nonisolated public enum SpacesTableMetrics {
  public static let columnMinWidth: CGFloat = 360
  public static let singleColumnMaxWidth: CGFloat = 520
  public static let columnCorner: CGFloat = 24
  public static let columnSpacing: CGFloat = 16
  public static let edgeInset: CGFloat = 20
  public static let topInset: CGFloat = 72
  public static let panelPadding: CGFloat = 14
  public static let headerSpacing: CGFloat = 10
  public static let headerGlyph: CGFloat = 22
  public static let cardSpacing: CGFloat = 12
  public static let cardCorner: CGFloat = 16
  public static let faceAspect: CGFloat = 0.72
  public static let footerPadding: CGFloat = 10
  public static let footerFavicon: CGFloat = 16
  public static let placeholderFavicon: CGFloat = 36
  public static let outlineWidth: CGFloat = 3
  public static let closeCorner: CGFloat = 44
  public static let pinchCloseScale: CGFloat = 0.85
}

nonisolated public enum SpacesTableInk {
  public static let footer = Color.white
  public static let footerText = Color.black
  public static let placeholder = Color.white.opacity(0.14)
}

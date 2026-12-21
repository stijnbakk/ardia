import ArdiaDeck
import ArdiaShell
import SwiftUI

struct SpacesOverviewProvider: ViewModifier {
  func body(content: Content) -> some View {
    content.environment(\.spacesOverview, { close in AnyView(SpacesTable(close: close)) })
  }
}

extension View {
  func spacesOverviewProvider() -> some View {
    modifier(SpacesOverviewProvider())
  }
}

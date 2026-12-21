import SwiftUI

nonisolated public struct SpacesOverviewKey: EnvironmentKey {
  public static let defaultValue: (@MainActor (_ close: @escaping () -> Void) -> AnyView)? = nil
}

nonisolated extension EnvironmentValues {
  public var spacesOverview: (@MainActor (_ close: @escaping () -> Void) -> AnyView)? {
    get { self[SpacesOverviewKey.self] }
    set { self[SpacesOverviewKey.self] = newValue }
  }
}

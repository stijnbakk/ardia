import Foundation

nonisolated public enum DeviceName {
  public static let current = name(model: ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? hardwareModel)

  static func name(model: String) -> String {
    model.hasPrefix("iPad") ? "iPad" : "iPhone"
  }

  private static var hardwareModel: String {
    var system = utsname()
    uname(&system)
    return withUnsafeBytes(of: &system.machine) { raw in
      String(cString: raw.bindMemory(to: CChar.self).baseAddress!)
    }
  }
}

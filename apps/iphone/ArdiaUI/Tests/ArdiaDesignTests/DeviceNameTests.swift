import Testing
@testable import ArdiaDesign

struct DeviceNameTests {
  @Test(arguments: [
    ("iPad16,3", "iPad"),
    ("iPad17,4", "iPad"),
    ("iPhone17,1", "iPhone"),
    ("arm64", "iPhone"),
  ])
  func `the model identifier names the device`(model: String, expected: String) {
    #expect(DeviceName.name(model: model) == expected)
  }
}

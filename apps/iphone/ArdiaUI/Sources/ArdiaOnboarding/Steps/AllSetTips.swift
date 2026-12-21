nonisolated public enum AllSetTips {
  public static func tips(archive: ArchiveInterval, pad: Bool = false) -> [String] {
    if pad {
      return [
        "Press ⌘T or tap New Tab in the sidebar.",
        "Hide the sidebar for a full-width page.",
        "Drag a tab beside the page to split.",
        archive.tip,
      ]
    }
    return [
      "Tap + to search.",
      "Flick a tab up to close it.",
      "Swipe a page to go back.",
      archive.tip,
    ]
  }
}

import ArdiaDeck
import ArdiaDuo
import SwiftUI
import UIKit

struct BrowserCommands: Commands {
  let keys: BrowserKeyCommands

  var body: some Commands {
    CommandGroup(replacing: .newItem) {
      button(.newTab)
      button(.newIncognitoTab)
      button(.openLocation)
      button(.closeTab)
    }
    CommandGroup(after: .textEditing) {
      button(.find)
    }
    CommandGroup(after: .toolbar) {
      button(.reload)
      button(.showAllTabs)
      if UIDevice.current.userInterfaceIdiom == .pad {
        Divider()
        Button("Toggle Sidebar") { PadLayoutState.shared.toggleSidebar() }
          .keyboardShortcut("s", modifiers: .command)
        Button("Toggle Split View") { PadLayoutState.shared.requestSplitToggle() }
          .keyboardShortcut("\\", modifiers: [.command, .option])
        Button("Show All Spaces") { PadLayoutState.shared.setSpaces(!PadLayoutState.shared.showsSpaces) }
          .keyboardShortcut("s", modifiers: [.command, .shift])
      }
    }
    CommandMenu("History") {
      button(.back)
      button(.forward)
      button(.reopenClosedTab)
    }
    CommandGroup(after: .windowArrangement) {
      ForEach(BrowserKeyCommand.tabNumbers, id: \.self) { number in
        button(.showTab(number))
      }
    }
  }

  private func button(_ command: BrowserKeyCommand) -> some View {
    Button(command.title) { keys.perform(command) }
      .keyboardShortcut(command.key, modifiers: command.modifiers)
      .disabled(!keys.isEnabled(command))
  }
}

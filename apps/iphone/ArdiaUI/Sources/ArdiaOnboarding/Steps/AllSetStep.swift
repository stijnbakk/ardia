import ArdiaDesign
import SwiftUI
#if os(iOS)
import UIKit
#endif

struct AllSetStep: View {
  let isLive: Bool

  @Environment(OnboardingController.self) private var controller
  @Environment(\.screenLayout) private var screenLayout

  private var pad: Bool {
    #if os(iOS)
    screenLayout == .wide && UIDevice.current.userInterfaceIdiom == .pad
    #else
    false
    #endif
  }

  var body: some View {
    let tips = AllSetTips.tips(archive: controller.settings.archiveInterval, pad: pad)
    OnboardingPage(title: Text("You’re all set!"), subtitle: "Happy browsing.", isLive: isLive) {
      OnboardingCard {
        ForEach(tips, id: \.self) { tip in
          Text(tip)
            .textRole(.body)
            .frame(maxWidth: .infinity, minHeight: OnboardingLayout.rowHeight, alignment: .leading)
            .padding(.horizontal, OnboardingLayout.rowInset)
          if tip != tips.last {
            OnboardingDivider()
          }
        }
      }
    } actions: {
      OnboardingPrimaryButton(title: "Start Browsing", action: controller.finish)
    }
  }
}

import SwiftUI

/// Says what isn't working, next to a button that fixes it.
struct SettingNotice: View {
    let message: String
    let symbolName: String
    let buttonTitle: String
    let action: () -> Void

    var body: some View {
        HStack {
            Label(message, systemImage: symbolName)
            Spacer()
            Button(buttonTitle, action: action)
        }
        .font(.callout)
    }
}

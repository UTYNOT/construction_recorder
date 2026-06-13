import SwiftUI
import UIKit

/// The Obli type ramp. Each helper keeps its designed base size but scales with
/// the user's iOS text-size setting (Dynamic Type) via `UIFontMetrics`, so a
/// foreman who bumps up text gets larger fonts everywhere. Growth is capped at
/// the app root (`.dynamicTypeSize(...accessibility2)`) so layouts don't break.
enum ObliTypography {
    static func display(_ size: CGFloat = 28) -> Font {
        scaled(size, weight: .bold, relativeTo: .largeTitle)
    }

    static func title(_ size: CGFloat = 20) -> Font {
        scaled(size, weight: .bold, relativeTo: .title2)
    }

    static func body(_ size: CGFloat = 16, weight: Font.Weight = .regular) -> Font {
        scaled(size, weight: uiWeight(weight), relativeTo: .body)
    }

    static func mono(_ size: CGFloat = 12, weight: Font.Weight = .medium) -> Font {
        scaled(size, weight: uiWeight(weight), relativeTo: .footnote, monospaced: true)
    }

    private static func scaled(_ size: CGFloat, weight: UIFont.Weight, relativeTo style: UIFont.TextStyle, monospaced: Bool = false) -> Font {
        let base = monospaced
            ? UIFont.monospacedSystemFont(ofSize: size, weight: weight)
            : UIFont.systemFont(ofSize: size, weight: weight)
        return Font(UIFontMetrics(forTextStyle: style).scaledFont(for: base))
    }

    private static func uiWeight(_ weight: Font.Weight) -> UIFont.Weight {
        switch weight {
        case .bold: .bold
        case .semibold: .semibold
        case .medium: .medium
        case .heavy: .heavy
        case .light: .light
        case .thin: .thin
        default: .regular
        }
    }
}

import SwiftUI

struct SourceChip: View {
    var source: RFIFieldSource

    private var iconName: String {
        switch source {
        case .fromNote: "mic"
        case .procore: "building.2"
        case .email: "envelope"
        case .obli: "sparkle.magnifyingglass"
        case .edited: "pencil"
        case .required: "asterisk"
        }
    }

    var body: some View {
        ObliTag(title: source.rawValue, systemImage: iconName)
            .accessibilityLabel("Source: \(source.rawValue)")
    }
}

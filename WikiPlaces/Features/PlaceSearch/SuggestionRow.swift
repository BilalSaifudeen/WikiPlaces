import SwiftUI

/// One search suggestion: the title with the typed characters in bold, the region below, and a checkmark when it is
/// the selected one.
struct SuggestionRow: View {
    let suggestion: PlaceSuggestion
    let isSelected: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(highlightedTitle)
                    .foregroundStyle(Color(.label))
                if !suggestion.subtitle.isEmpty {
                    Text(suggestion.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Color(.secondaryLabel))
                }
            }
            Spacer()
            if isSelected {
                Image(systemName: "checkmark")
                    .fontWeight(.semibold)
                    .foregroundStyle(.tint)
            }
        }
        // One VoiceOver element that reads the plain text: the bold parts are visual only.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityTitle)
    }

    /// The title with the parts that match the query in bold. MapKit reports those parts as UTF-16 ranges, which are
    /// converted to `String` and then `AttributedString` positions.
    private var highlightedTitle: AttributedString {
        var title = AttributedString(suggestion.title)
        for range in suggestion.titleHighlights {
            guard let stringRange = Range(range, in: suggestion.title),
                let attributedRange = Range(stringRange, in: title)
            else { continue }
            title[attributedRange].inlinePresentationIntent = .stronglyEmphasized
        }
        return title
    }

    private var accessibilityTitle: String {
        suggestion.subtitle.isEmpty ? suggestion.title : "\(suggestion.title), \(suggestion.subtitle)"
    }
}

#Preview {
    List {
        SuggestionRow(
            suggestion: PlaceSuggestion(
                title: "Amsterdam",
                subtitle: "North Holland, Netherlands",
                titleHighlights: [NSRange(location: 0, length: 5)]
            ),
            isSelected: true
        )
        SuggestionRow(
            suggestion: PlaceSuggestion(title: "Amstel River", subtitle: "Netherlands"),
            isSelected: false
        )
    }
}

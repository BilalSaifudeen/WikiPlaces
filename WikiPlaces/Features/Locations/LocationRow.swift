import SwiftUI

/// One location in the list: its name, or "Unnamed place" when the payload has none, and an icon that says the row
/// opens another app.
struct LocationRow: View {
    let location: Location

    var body: some View {
        HStack {
            label
            Spacer()
            Image(systemName: "arrow.up.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color(.tertiaryLabel))
                // Decorative: the button's hint already says the row opens Wikipedia.
                .accessibilityHidden(true)
        }
    }

    private var label: some View {
        // `Label` gives VoiceOver only the title; the pin is decorative.
        Label {
            if let name = location.name {
                // Explicit colours: in a button, `.primary`/`.secondary` are shades of the accent colour.
                Text(name)
                    .foregroundStyle(Color(.label))
            } else {
                Text("Unnamed place")
                    .italic()
                    .foregroundStyle(Color(.secondaryLabel))
            }
        } icon: {
            Image(systemName: "mappin.circle.fill")
                .foregroundStyle(.tint)
        }
    }
}

#Preview {
    List {
        LocationRow(
            location: Location(name: "Amsterdam", coordinate: Coordinate(latitude: 52.3547, longitude: 4.8340)!))
        LocationRow(location: Location(name: nil, coordinate: Coordinate(latitude: 40.4380, longitude: -3.7495)!))
    }
}

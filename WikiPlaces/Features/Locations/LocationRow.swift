import SwiftUI

/// One location in the list: its name, or "Unnamed place" when the payload has none.
struct LocationRow: View {
    let location: Location

    var body: some View {
        // `Label` gives VoiceOver only the title; the pin is decorative.
        Label {
            if let name = location.name {
                Text(name)
            } else {
                Text("Unnamed place")
                    .italic()
                    .foregroundStyle(.secondary)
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

import SwiftUI

/// One location in the list: its name, the area it's in underneath, and an icon that says the row opens another app.
///
/// A location without a name takes the landmark Apple found there as its title ("Parque de la Casa de Campo"), in grey
/// italics to show it isn't from the list; without a landmark it's "Unnamed location".
struct LocationRow: View {
    let location: Location
    /// `nil` while the area is being looked up.
    let area: AreaLookup?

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
        // `Label` gives VoiceOver only the texts; the pin is decorative. The button reads them as one element:
        // "Amsterdam, Amsterdam, Netherlands".
        Label {
            VStack(alignment: .leading, spacing: 2) {
                title
                subtitle
                    .font(.subheadline)
                    .foregroundStyle(Color(.secondaryLabel))
            }
        } icon: {
            Image(systemName: "mappin.circle.fill")
                .foregroundStyle(.tint)
        }
    }

    @ViewBuilder
    private var title: some View {
        if let name = location.name {
            // Explicit colours: in a button, `.primary`/`.secondary` are shades of the accent colour.
            Text(name)
                .foregroundStyle(Color(.label))
        } else {
            Group {
                if case .found(let area) = area, let landmark = area.landmark {
                    Text(landmark)
                } else {
                    Text("Unnamed location")
                }
            }
            .italic()
            .foregroundStyle(Color(.secondaryLabel))
        }
    }

    @ViewBuilder
    private var subtitle: some View {
        switch area {
        case .found(let area):
            // A nameless location shows the landmark as its title, so the subtitle leaves it out.
            if let subtitle = location.name == nil ? area.subtitleBelowLandmark : area.subtitle {
                Text(subtitle)
            } else {
                coordinateText
            }
        case .unavailable:
            coordinateText
        case nil:
            // A grey bar the size of a typical area, so the row doesn't grow when the answer arrives. VoiceOver skips
            // it: there is nothing to read yet.
            Text(verbatim: "Amsterdam, Netherlands")
                .redacted(reason: .placeholder)
                .accessibilityHidden(true)
        }
    }

    private var coordinateText: some View {
        Text(location.coordinate.displayText)
            .accessibilityLabel(location.coordinate.spokenText)
    }
}

extension PlaceArea {
    /// Under a location's name: "Rijksmuseum, Amsterdam" when there is a landmark, otherwise "Amsterdam, Netherlands",
    /// or just "India" without a city.
    var subtitle: String? {
        if let landmark {
            Self.joined([landmark, city ?? region])
        } else {
            Self.joined([city, region])
        }
    }

    /// Under a landmark shown as the title: "Madrid, Spain".
    var subtitleBelowLandmark: String? {
        Self.joined([city, region])
    }

    /// The parts that are there, each once (a city-state's city and country have the same name), or `nil` if none.
    private static func joined(_ parts: [String?]) -> String? {
        let parts = parts.compactMap(\.self).reduce(into: [String]()) { parts, part in
            if !parts.contains(part) { parts.append(part) }
        }
        return parts.isEmpty ? nil : parts.joined(separator: ", ")
    }
}

extension Coordinate {
    /// "52.3547° N, 4.8340° E": four decimals (about 11 m) are plenty for a list.
    fileprivate var displayText: String {
        String(
            localized:
                "\(abs(latitude), format: Self.degrees)° \(latitudeHemisphere), \(abs(longitude), format: Self.degrees)° \(longitudeHemisphere)"
        )
    }

    /// What VoiceOver reads instead: "52.3547 degrees north, 4.834 degrees east".
    fileprivate var spokenText: String {
        String(
            localized:
                "\(abs(latitude), format: Self.degrees) degrees \(spokenLatitudeHemisphere), \(abs(longitude), format: Self.degrees) degrees \(spokenLongitudeHemisphere)"
        )
    }

    private static let degrees = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(4))

    private var latitudeHemisphere: String {
        latitude >= 0 ? String(localized: "N", comment: "North") : String(localized: "S", comment: "South")
    }

    private var longitudeHemisphere: String {
        longitude >= 0 ? String(localized: "E", comment: "East") : String(localized: "W", comment: "West")
    }

    private var spokenLatitudeHemisphere: String {
        latitude >= 0 ? String(localized: "north") : String(localized: "south")
    }

    private var spokenLongitudeHemisphere: String {
        longitude >= 0 ? String(localized: "east") : String(localized: "west")
    }
}

#Preview {
    List {
        LocationRow(
            location: Location(name: "Amsterdam", coordinate: Coordinate(latitude: 52.3547, longitude: 4.8340)!),
            area: .found(PlaceArea(landmark: nil, city: "Amsterdam", region: "Netherlands")!)
        )
        LocationRow(
            location: Location(name: "Mumbai", coordinate: Coordinate(latitude: 19.0824, longitude: 72.8111)!),
            area: nil
        )
        LocationRow(
            location: Location(name: nil, coordinate: Coordinate(latitude: 40.4380, longitude: -3.7495)!),
            area: .found(PlaceArea(landmark: "Parque de la Casa de Campo", city: "Madrid", region: "Spain")!)
        )
        LocationRow(
            location: Location(name: nil, coordinate: Coordinate(latitude: 0, longitude: 0)!),
            area: .unavailable
        )
    }
}

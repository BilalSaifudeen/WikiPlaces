import Foundation

/// The assignment's list of locations, relative to `https://raw.githubusercontent.com`.
nonisolated struct LocationsRequest: Request {
    typealias Response = LocationsResponseDTO

    let path = "abnamrocoesd/assignment-ios/main/locations.json"
}

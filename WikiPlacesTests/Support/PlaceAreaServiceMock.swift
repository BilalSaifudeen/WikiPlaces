import Foundation
import os

@testable import WikiPlaces

/// A `PlaceAreaService` with fixed answers per coordinate.
///
/// A coordinate in `areas` gets that answer (`nil` means not found). Any other coordinate waits until its task is
/// cancelled, so by default nothing changes while a snapshot is taken.
///
/// `nonisolated` and `Sendable`, like the protocol; the lock guards the recorded calls.
nonisolated final class PlaceAreaServiceMock: PlaceAreaService {
    private let areas: [Coordinate: PlaceArea?]
    private let recorded = OSAllocatedUnfairLock<[Coordinate]>(initialState: [])

    init(_ areas: [Coordinate: PlaceArea?] = [:]) {
        self.areas = areas
    }

    /// The coordinates asked for, in order.
    var requests: [Coordinate] {
        recorded.withLock { $0 }
    }

    func area(at coordinate: Coordinate) async -> PlaceArea? {
        recorded.withLock { $0.append(coordinate) }
        if let area = areas[coordinate] {
            return area
        }
        // Sleeping throws as soon as the task is cancelled, which ends the wait.
        try? await Task.sleep(for: .seconds(3600))
        return nil
    }
}

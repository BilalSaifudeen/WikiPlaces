import Foundation

/// What the locations screen shows. The view has UI for every case.
enum LocationsViewState: Equatable {
    /// Nothing loaded yet; the screen starts loading when it appears.
    case idle
    case loading
    case loaded([Location])
    /// The request succeeded but returned no locations.
    case empty
    case failed(message: String)
}

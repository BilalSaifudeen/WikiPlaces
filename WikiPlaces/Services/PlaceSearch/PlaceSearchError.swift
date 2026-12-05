import Foundation
import MapKit

/// Why a place search or looking up a place's coordinates failed.
nonisolated enum PlaceSearchError: Error, Equatable, Sendable {
    /// No connection, or the search service couldn't be reached.
    case offline
    /// The place has no coordinates on the map.
    case notFound
    /// The search was cancelled (e.g. the screen closed). Not shown to the user.
    case cancelled
    case failed

    /// Maps MapKit and network errors. MapKit wraps network problems in its own errors, so the underlying error is
    /// checked too.
    init(_ error: any Error) {
        if error is CancellationError {
            self = .cancelled
            return
        }
        let nsError = error as NSError
        let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? NSError
        for candidate in [nsError, underlying].compactMap(\.self) where candidate.domain == NSURLErrorDomain {
            switch URLError.Code(rawValue: candidate.code) {
            case .cancelled:
                self = .cancelled
                return
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .timedOut, .cannotFindHost,
                .cannotConnectToHost:
                self = .offline
                return
            default:
                break
            }
        }
        if nsError.domain == MKErrorDomain, nsError.code == Int(MKError.Code.placemarkNotFound.rawValue) {
            self = .notFound
            return
        }
        self = .failed
    }
}

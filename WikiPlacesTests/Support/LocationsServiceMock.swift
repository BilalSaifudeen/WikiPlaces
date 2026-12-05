import Foundation
import os

@testable import WikiPlaces

/// A `LocationsService` whose answers the test controls.
///
/// Each call to `locations()` takes the next answer from the list given to `init`. Once the list is used up, or for
/// a `.pending` answer, the call waits until the test calls `answer(with:)`, or until its task is cancelled (then it
/// throws `.transport(URLError(.cancelled))`, like `URLSessionAPIClient`).
///
/// `nonisolated` and `Sendable`: the protocol is, and view models call it from the main actor while tests answer from
/// their own task. A `final class` because the answers are shared state; the lock makes that state safe.
nonisolated final class LocationsServiceMock: LocationsService {
    enum Answer: Sendable {
        case success([Location])
        case failure(APIError)
        case pending
    }

    /// Yields once per call to `locations()`, so a test can wait until the view model has started waiting.
    let calls: AsyncStream<Void>

    private let answers: OSAllocatedUnfairLock<[Answer]>
    private let callsContinuation: AsyncStream<Void>.Continuation
    private let pendingAnswers: AsyncStream<Result<[Location], APIError>>
    private let pendingContinuation: AsyncStream<Result<[Location], APIError>>.Continuation

    init(_ answers: Answer...) {
        self.answers = OSAllocatedUnfairLock(initialState: answers)
        (calls, callsContinuation) = AsyncStream.makeStream()
        (pendingAnswers, pendingContinuation) = AsyncStream.makeStream()
    }

    func locations() async throws(APIError) -> [Location] {
        callsContinuation.yield()
        let answer = answers.withLock { $0.isEmpty ? .pending : $0.removeFirst() }
        switch answer {
        case .success(let locations):
            return locations
        case .failure(let error):
            throw error
        case .pending:
            // An AsyncStream iterator returns `nil` when its task is cancelled, which ends the loop.
            for await result in pendingAnswers {
                return try result.get()
            }
            throw .transport(URLError(.cancelled))
        }
    }

    /// Answers the call that is waiting.
    func answer(with result: Result<[Location], APIError>) {
        pendingContinuation.yield(result)
    }

    /// Waits until `locations()` has been called (again).
    func waitForCall() async {
        for await _ in calls { return }
    }
}

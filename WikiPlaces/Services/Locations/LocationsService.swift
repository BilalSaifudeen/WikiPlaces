import Foundation

/// Loads the locations to show in the list.
nonisolated protocol LocationsService: Sendable {
    func locations() async throws(APIError) -> [Location]
}

nonisolated struct LiveLocationsService: LocationsService {
    private let client: any APIClient

    init(client: any APIClient) {
        self.client = client
    }

    /// `@concurrent`, like the client: mapping DTOs to domain models also stays off the caller's actor.
    @concurrent
    func locations() async throws(APIError) -> [Location] {
        try await client.send(LocationsRequest()).toDomain()
    }
}

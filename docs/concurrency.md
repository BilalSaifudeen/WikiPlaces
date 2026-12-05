# Concurrency

Swift 6 language mode: data races are compile errors. Both targets use the "approachable
concurrency" settings and default `MainActor` isolation (build settings
`SWIFT_APPROACHABLE_CONCURRENCY` and `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`).

## Isolation per folder

Everything is on the main actor unless it opts out:

| Folders | Isolation | Why |
|---|---|---|
| `App/`, `Features/`, `DesignSystem/` | `MainActor` (default) | UI and view models belong on the main thread |
| `Models/` | `nonisolated` `Sendable` value types | Plain data, safe anywhere |
| `Networking/`, `Services/` | `nonisolated` types, `@concurrent` for heavy async work | Network and decoding work stays off the main thread |
| `Services/Wikipedia/` | `MainActor` (default) | It calls `UIApplication`, which is main-actor only |
| `Services/PlaceSearch/` | `MainActor` (default) | `MKLocalSearchCompleter` is driven from the UI and calls its delegate on the main thread |

## Rules

- Domain models and DTOs are `Sendable` structs, marked `nonisolated`.
- Service protocols are `Sendable`. Implementations are stateless `nonisolated` structs; use an
  `actor` only when a service needs mutable state (e.g. a cache).
- A `nonisolated` async function runs on its caller's actor (`nonisolated(nonsending)`, the
  approachable concurrency default), so non-`Sendable` values such as `CLPlacemark` never cross
  actors. Use `@concurrent` for async work that must run off the caller's actor (e.g. decoding).
- Start screen work with SwiftUI's `.task { }`, so it is cancelled when the view disappears.
- Treat `CancellationError` as "stop quietly", never as a failure state.
- Wrap callback/delegate APIs (e.g. `MKLocalSearchCompleter`) in `AsyncStream`, and clean up in
  `onTermination`.
- No `DispatchQueue`, no `@unchecked Sendable` and no `nonisolated(unsafe)` without a comment that
  explains why it is safe.
- Tests are `async` Swift Testing functions; mocks are `Sendable`.
- Test types are main-actor by default too. A test type used off the main actor (e.g. a
  `Decodable` payload the client decodes) must be `nonisolated`, or its conformance is
  main-actor-only and the compiler rejects it ("isolated conformance").
- APIs throw typed errors where the caller handles every case: `throws(APIError)`.

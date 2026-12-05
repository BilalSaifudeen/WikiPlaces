# Architecture

MVVM with SwiftUI, iOS 17+, `@Observable` view models. One app target; the structure comes from
folders and the layer rules below, not from modules.

## Layers

```
View → ViewModel → Service → APIClient → URLSession
```

- **View** renders `viewModel.state` and forwards user actions to the view model. It never calls
  a service.
- **ViewModel** (`@Observable`) owns the screen's state, calls services and maps results to view
  state.
- **Service** contains app logic behind a protocol (e.g. `LocationsService`, `WikipediaService`,
  `PlaceSearchService`, `PlaceAreaService`).
- **APIClient** sends typed requests and decodes responses.
- JSON is decoded into **DTOs** that mirror the payload, then mapped to **domain models**
  (`Location`). Only the mapping changes when the payload changes.

## Folders (`WikiPlaces/`)

| Folder | Contains | May use |
|---|---|---|
| `App/` | `WikiPlacesApp`, `AppView`, `AppRouter`, `AppDependencies` | everything |
| `Features/Locations/` | Locations list view + view model | `Services`, `Models`, `DesignSystem` |
| `Features/PlaceSearch/` | Place search sheet + view model | `Services`, `Models`, `DesignSystem` |
| `DesignSystem/` | Shared SwiftUI components and styles | `Models` |
| `Services/` | Service protocols + live implementations, DTOs | `Networking`, `Models` |
| `Networking/` | `Request`, `APIClient`, `URLSessionAPIClient`, `APIError` | – |
| `Models/` | Domain types (`Location`, …) | – |

- Features never use each other. Only `App/` knows about more than one feature.
- Folders are created when their first file arrives (git doesn't track empty folders).
- The compiler doesn't enforce these boundaries; reviews do.

## Wide screens

On iPad the list and the search button stay at most `ReadableWidth.maximum` (700 points) wide, centred, like
UIKit's readable content guide. Every iPhone is narrower, so its layout doesn't change. The search sheet is a form
sheet on iPad and needs nothing extra.

## Dependency injection

- Constructor injection: every view model and service takes its dependencies as protocols in
  `init`.
- `AppDependencies` is the composition root: it holds the live implementations and is created
  once at launch.
- `AppRouter` builds view models from `AppDependencies`. Tests pass mocks to `init` directly.
- No service locators, no `@Environment` for services, no DI libraries.

## Navigation

- `@Observable AppRouter` builds the screens' view models and holds the currently presented sheet.
- Nothing is pushed yet, so there is no `[Route]` path. Add one (with a `Route` enum for
  `NavigationStack(path:)`) when the first pushed screen arrives.
- Views ask the router to navigate; they don't create destination views themselves.
- `AppRouter.sheet` is an enum (`.placeSearch`) bound to `.sheet(item:)` in `AppView`. The search
  sheet opens from the "Search for a place" button pinned below the list, and closes itself
  through an `onClose` closure the router passes to its view model.

## View state

Every screen models its state as an enum, and the view has UI for each case, for example:

```swift
enum ViewState<Value> {
    case idle
    case loading
    case loaded(Value)
    case failed(message: String)
}
```

Screens add cases when they need them (e.g. `empty`, `noResults`, `resolving`). Errors are
always visible to the user, with a retry where it makes sense.

## Opening Wikipedia

- Contract with the modified Wikipedia app: `wikipedia://places?lat=<latitude>&lon=<longitude>`
  - Decimal degrees with `.` as separator; `lat` in [-90, 90], `lon` in [-180, 180].
  - Missing or invalid values: Wikipedia opens the Places tab without centring. No name parameter.
  - We write six decimals (about 11 cm) in every locale, never exponent notation.
- `WikipediaDeepLink` builds the URL from a `Coordinate` (pure function, unit-tested).
- `URLOpening` protocol wraps `UIApplication.open`; tests use a fake that records URLs.
- `WikipediaService` combines both. The view model calls it when a row is tapped.
- We don't ask `canOpenURL` first (that would need `LSApplicationQueriesSchemes` in a hand-written
  Info.plist). `UIApplication.open` reports whether it opened an app; when it didn't (e.g.
  Wikipedia isn't installed), the view model sets a flag and the view shows an alert.

## Place search

- `PlaceSearchService` protocol, live implementation with MapKit (`MapKitPlaceSearchService`):
  - `MKLocalSearchCompleter` for suggestions while typing, wrapped in an `AsyncStream`
  - `MKLocalSearch` to look up the chosen suggestion's coordinates, only when "Open in Wikipedia"
    is tapped
- MapKit types are mapped to our own `PlaceSuggestion` model, so view models and tests never
  touch MapKit.
- Two seams let tests run the wrapper's own logic offline:
  - the coordinate lookup is an `init` closure (the live one calls `MKLocalSearch`);
  - completer results arrive as `PlaceCompletion`, a protocol `MKLocalSearchCompletion` adopts,
    so tests pass fakes to `deliver(_:)`.
- Flow: select a suggestion, tap "Open in Wikipedia"; the sheet looks up the coordinates, opens
  Wikipedia and closes on success. Errors (not found, offline, Wikipedia missing) show an alert in
  the sheet and keep the selection. Editing the query clears the selection.

## Place areas

- Each row shows what Apple knows about its coordinate, through `PlaceAreaService`
  (`GeocoderPlaceAreaService`, reverse geocoding with `CLGeocoder`). It returns a `PlaceArea`
  model: landmark (e.g. "Rijksmuseum"), city and region (country, or ocean at sea).
- Rows read "Landmark, City" when there is a landmark, otherwise "City, Country", or only the
  country without a city (Apple abbreviates some regions, e.g. "MH"). A location without a name
  takes the landmark as its title, in grey italics; without one it's "Unnamed location". When
  nothing is found, the row shows the coordinate.
- Each row looks up its own area from its `.task`, through the view model, which caches results
  by location. Only visible rows ask, which respects Apple's geocoding rate limit. Refresh keeps
  found areas and retries the others.
- `CLGeocoder` is deprecated from iOS 26 in favour of `MKReverseGeocodingRequest`, which iOS 17
  doesn't have. Switch when the minimum reaches iOS 26.
- Like the MapKit search, the geocoder sits behind a lookup closure and a placemark protocol
  (`AreaPlacemark`), so tests run the mapping offline.


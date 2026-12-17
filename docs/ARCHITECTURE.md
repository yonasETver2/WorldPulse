# WorldPulse technical architecture

## Mobile
Flutter / Dart, Material 3, feature-oriented structure:
- `core`: API client, token store, theme, localization
- `features/auth`: guest, login, registration
- `features/feed`: feed, search and filters
- `features/articles`: article detail and bookmarks
- `features/events`: event discovery and detail
- `features/explore`: countries, topics and social pulse
- `features/profile`: language, theme and preferences

The app is guest-first. Sign-in is required only for syncing bookmarks and preferences.

## Backend
Express REST API under `/api/v1`.
- Authentication: bcrypt password hashes, short-lived JWT access tokens, rotating opaque refresh tokens stored as SHA-256 hashes.
- News: normalized articles, provider attribution and search filters.
- Events: UTC timestamps, optional timezone and PostGIS geography.
- Social: only records from approved, authorized integrations.
- Ingestion: RSS by default; GNews and Eventbrite optional adapters.
- Health: database readiness endpoint.

## Ingestion flow
Provider adapter -> source record -> normalization -> canonical URL / provider ID dedupe -> database -> feed API.
Every item retains source name, source URL, original URL and published timestamp. The app should link to the original publisher and avoid reproducing full copyrighted articles.

## Search dimensions
`q`, `category`, `country`, `language`, `sourceId`, `from`, `to`, `sort`, `limit`, `offset`.
Events additionally support `online`, `lat`, `lng`, `radiusKm`.

## Future scale
For production multi-instance operation, move ingestion into a dedicated worker using Redis/BullMQ, add OpenSearch when PostgreSQL full-text search is insufficient, and use CDN-backed media only where licensing permits.

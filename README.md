# WorldPulse v1 — Flutter + Node.js + PostgreSQL

WorldPulse is a global discovery app for news, public social trends and events.

## Included
- Flutter Material 3 app with Home, Explore, Events, Saved and Profile tabs
- Guest-first browsing, login/register UI and local session storage
- English, Amharic and Afaan Oromoo localization files
- Light/dark/system theme selection
- News feed search, category/country/language/date/sort filters
- Article detail screen and bookmarks
- Events discovery and event details
- Express API with validation, rate limits, JWT access tokens and rotating refresh tokens
- PostgreSQL/PostGIS schema
- RSS news ingestion and optional GNews / Eventbrite adapters
- Provider/source metadata and ingestion run logging

## 1. Backend local setup
Requirements: Node.js 20+, PostgreSQL 15+, PostGIS.

```bash
cd backend
cp .env.example .env
npm install
```
Set `DATABASE_URL` and a random `JWT_ACCESS_SECRET` (at least 32 characters).
Apply schema:
```bash
psql "$DATABASE_URL" -f ../database/schema.sql
```
Run:
```bash
npm run dev
```
API base: `http://localhost:4000/api/v1`
Health: `http://localhost:4000/api/v1/health`

Optional provider credentials:
- `GNEWS_API_KEY`: enables GNews article ingestion
- `EVENTBRITE_PRIVATE_TOKEN`: enables Eventbrite event ingestion
- `RSS_FEEDS_JSON`: JSON array of permitted RSS feed definitions
- `INGESTION_INTERVAL_MINUTES`: defaults to 30

Example `RSS_FEEDS_JSON`:
```json
[
  {"name":"Example Publisher","url":"https://example.com/rss.xml","countryCode":"US","languageCode":"en","category":"World","termsUrl":"https://example.com/terms"}
]
```
Only add feeds you are authorized to ingest. Respect each provider's terms, copyright, attribution and retention rules.

## 2. Flutter setup
Requirements: Flutter stable with Dart 3.4+.

```bash
cd mobile
flutter pub get
flutter gen-l10n
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api/v1
```
Android emulator uses `10.0.2.2` to reach host localhost. iOS simulator can use `127.0.0.1`. A physical device must use your computer's LAN IP. For production use HTTPS Render URL.

## 3. Render deployment
- Create a Render Web Service using `backend/` as root directory.
- Build command: `npm install`
- Start command: `npm start`
- Add environment variables from `.env.example`.
- Use a managed PostgreSQL database with PostGIS enabled.
- Apply `database/schema.sql` to the deployed database.
- Set `CORS_ORIGIN` to the production web origins that actually need browser access. Native mobile apps do not use browser CORS in the same way.
- Set `NODE_ENV=production`, strong secrets and provider credentials in Render environment settings.
- Add a separate worker service for ingestion for reliable production scheduling. The included in-process scheduler is suitable for a single-instance starter deployment, not horizontal scaling.

## 4. Production readiness checklist
This is a production-oriented starter, not a certified production release. Before public launch:
- Configure TLS/HTTPS, secret rotation and database backups.
- Use a managed job queue/worker (e.g. Redis + BullMQ) instead of in-process cron for multi-instance deployments.
- Add email verification, password reset, abuse prevention and account deletion/export.
- Add provider-specific compliance, attribution, deletion and takedown handling.
- Add automated tests, CI, monitoring, alerting and database migrations.
- Add moderation and editorial review for social content.
- Do not represent popularity or AI summaries as proof that a claim is true.
- Confirm each provider's current API availability, commercial use terms, quotas and country coverage.

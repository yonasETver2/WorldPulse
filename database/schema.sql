CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS postgis;

CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  display_name TEXT NOT NULL,
  preferred_language VARCHAR(12) NOT NULL DEFAULT 'en',
  theme_mode TEXT NOT NULL DEFAULT 'system' CHECK (theme_mode IN ('system','light','dark')),
  country_code CHAR(2),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS refresh_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash TEXT NOT NULL UNIQUE,
  expires_at TIMESTAMPTZ NOT NULL,
  revoked_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS refresh_tokens_user_idx ON refresh_tokens(user_id);

CREATE TABLE IF NOT EXISTS sources (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  source_type TEXT NOT NULL CHECK (source_type IN ('publisher','social','events','rss')),
  website_url TEXT,
  country_code CHAR(2),
  language_code VARCHAR(12),
  attribution_text TEXT,
  terms_url TEXT,
  enabled BOOLEAN NOT NULL DEFAULT true,
  last_success_at TIMESTAMPTZ,
  last_error TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(name, source_type)
);

CREATE TABLE IF NOT EXISTS articles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  source_id UUID REFERENCES sources(id) ON DELETE SET NULL,
  provider_item_id TEXT,
  title TEXT NOT NULL,
  summary TEXT,
  canonical_url TEXT NOT NULL UNIQUE,
  image_url TEXT,
  author TEXT,
  language_code VARCHAR(12) NOT NULL DEFAULT 'und',
  category TEXT,
  country_code CHAR(2),
  region TEXT,
  city TEXT,
  published_at TIMESTAMPTZ,
  ingested_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  fingerprint TEXT,
  status TEXT NOT NULL DEFAULT 'published' CHECK (status IN ('published','under_review','removed')),
  raw_metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  UNIQUE(source_id, provider_item_id)
);
CREATE INDEX IF NOT EXISTS articles_published_idx ON articles(published_at DESC);
CREATE INDEX IF NOT EXISTS articles_category_idx ON articles(category);
CREATE INDEX IF NOT EXISTS articles_country_idx ON articles(country_code);
CREATE INDEX IF NOT EXISTS articles_language_idx ON articles(language_code);
CREATE INDEX IF NOT EXISTS articles_search_idx ON articles USING GIN (
  to_tsvector('simple', coalesce(title,'') || ' ' || coalesce(summary,''))
);

CREATE TABLE IF NOT EXISTS social_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  source_id UUID REFERENCES sources(id) ON DELETE SET NULL,
  provider_item_id TEXT NOT NULL,
  author_label TEXT,
  text_excerpt TEXT NOT NULL,
  permalink TEXT NOT NULL,
  media_url TEXT,
  language_code VARCHAR(12) DEFAULT 'und',
  country_code CHAR(2),
  topic TEXT,
  published_at TIMESTAMPTZ,
  metrics JSONB NOT NULL DEFAULT '{}'::jsonb,
  visibility_status TEXT NOT NULL DEFAULT 'public',
  raw_metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  UNIQUE(source_id, provider_item_id)
);

CREATE TABLE IF NOT EXISTS events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  source_id UUID REFERENCES sources(id) ON DELETE SET NULL,
  provider_item_id TEXT,
  title TEXT NOT NULL,
  description TEXT,
  category TEXT,
  organizer TEXT,
  image_url TEXT,
  event_url TEXT,
  starts_at TIMESTAMPTZ NOT NULL,
  ends_at TIMESTAMPTZ,
  timezone TEXT,
  is_online BOOLEAN NOT NULL DEFAULT false,
  venue_name TEXT,
  address TEXT,
  country_code CHAR(2),
  city TEXT,
  location GEOGRAPHY(POINT, 4326),
  language_code VARCHAR(12) DEFAULT 'und',
  status TEXT NOT NULL DEFAULT 'published',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(source_id, provider_item_id)
);
CREATE INDEX IF NOT EXISTS events_start_idx ON events(starts_at);
CREATE INDEX IF NOT EXISTS events_location_idx ON events USING GIST(location);
CREATE INDEX IF NOT EXISTS events_country_idx ON events(country_code);

CREATE TABLE IF NOT EXISTS bookmarks (
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  item_type TEXT NOT NULL CHECK (item_type IN ('article','event','social')),
  item_id UUID NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY(user_id, item_type, item_id)
);

CREATE TABLE IF NOT EXISTS user_topic_follows (
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  topic TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY(user_id, topic)
);
CREATE TABLE IF NOT EXISTS user_country_follows (
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  country_code CHAR(2) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY(user_id, country_code)
);
CREATE TABLE IF NOT EXISTS user_preferences (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  notification_breaking BOOLEAN NOT NULL DEFAULT true,
  notification_events BOOLEAN NOT NULL DEFAULT true,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS ingestion_runs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  source_id UUID REFERENCES sources(id) ON DELETE SET NULL,
  started_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  finished_at TIMESTAMPTZ,
  status TEXT NOT NULL DEFAULT 'running',
  items_seen INTEGER NOT NULL DEFAULT 0,
  items_saved INTEGER NOT NULL DEFAULT 0,
  error_message TEXT
);


import 'dotenv/config';

import { pool } from '../db.js';
import { fetchRssFeed } from '../providers/rss.js';
import { fetchGNews } from '../providers/gnews.js';
import { fetchEventbrite } from '../providers/eventbrite.js';

function rssConfig() {
  try {
    return JSON.parse(process.env.RSS_FEEDS_JSON || '[]');
  } catch {
    console.error('RSS_FEEDS_JSON is invalid JSON');
    return [];
  }
}

// Assign a category based on the article's actual content.
// The first category with the highest number of keyword matches wins.
const CATEGORY_RULES = [
  {
    name: 'Sports',
    keywords: [
      /\bfootball\b/i, /\bsoccer\b/i, /\bbasketball\b/i,
      /\btennis\b/i, /\bcricket\b/i, /\bchampions league\b/i,
      /\bworld cup\b/i, /\bpremier league\b/i, /\bFIFA\b/i,
      /\bNBA\b/i, /\bOlympics?\b/i, /\bathlete\b/i,
      /\bmatch\b/i, /\btournament\b/i, /\bcoach\b/i,
      /\bgoal\b/i, /\bteam\b/i, /\bplayer\b/i,
    ],
  },
  {
    name: 'Business',
    keywords: [
      /\beconomy\b/i, /\beconomic\b/i, /\bmarket\b/i,
      /\bstock\b/i, /\bshares\b/i, /\binflation\b/i,
      /\binterest rates?\b/i, /\bcentral bank\b/i,
      /\btrade\b/i, /\bcompany\b/i, /\bcompanies\b/i,
      /\bbusiness\b/i, /\bfinance\b/i, /\binvestment\b/i,
      /\bcurrency\b/i, /\bdollar\b/i, /\bexports?\b/i,
      /\bimports?\b/i, /\bGDP\b/i, /\bbank\b/i,
    ],
  },
  {
    name: 'Technology',
    keywords: [
      /\btechnology\b/i, /\btech\b/i, /\bartificial intelligence\b/i,
      /\bmachine learning\b/i, /\bsoftware\b/i, /\bcybersecurity\b/i,
      /\bcyber attack\b/i, /\bdata breach\b/i, /\bstartup\b/i,
      /\bsmartphone\b/i, /\bApple\b/i, /\bGoogle\b/i,
      /\bMicrosoft\b/i, /\bOpenAI\b/i, /\brobot\b/i,
      /\bsemiconductor\b/i, /\bchip\b/i, /\bapp\b/i,
    ],
  },
  {
    name: 'Health',
    keywords: [
      /\bhealth\b/i, /\bhealthcare\b/i, /\bhospital\b/i,
      /\bmedical\b/i, /\bmedicine\b/i, /\bdisease\b/i,
      /\bvirus\b/i, /\bvaccine\b/i, /\boutbreak\b/i,
      /\bdoctor\b/i, /\bpatient\b/i, /\bmental health\b/i,
      /\bWHO\b/i, /\bclinical trial\b/i, /\bpublic health\b/i,
    ],
  },
  {
    name: 'Politics',
    keywords: [
      /\bpolitic/i, /\belection\b/i, /\belections\b/i,
      /\bpresident\b/i, /\bprime minister\b/i,
      /\bparliament\b/i, /\bgovernment\b/i,
      /\bminister\b/i, /\bpolitical party\b/i,
      /\bopposition\b/i, /\bcongress\b/i, /\bsenate\b/i,
      /\bdiplomacy\b/i, /\bdiplomatic\b/i,
      /\bpolicy\b/i, /\bconstitution\b/i,
      /\bvote\b/i, /\bvoting\b/i, /\bcabinet\b/i,
    ],
  },
  {
    name: 'Education',
    keywords: [
      /\beducation\b/i, /\bschool\b/i, /\buniversity\b/i,
      /\bcollege\b/i, /\bstudent\b/i, /\bstudents\b/i,
      /\bteacher\b/i, /\bteachers\b/i, /\bcurriculum\b/i,
      /\bscholarship\b/i, /\bacademic\b/i,
      /\bclassroom\b/i, /\bexamination\b/i,
    ],
  },
  {
    name: 'Culture',
    keywords: [
      /\bculture\b/i, /\bart\b/i, /\bartist\b/i,
      /\bmusic\b/i, /\bfilm\b/i, /\bmovie\b/i,
      /\bfestival\b/i, /\bheritage\b/i, /\bmuseum\b/i,
      /\bbook\b/i, /\bauthor\b/i, /\bentertainment\b/i,
      /\bcelebrity\b/i, /\btheatre\b/i, /\bliterature\b/i,
    ],
  },
];

function classifyArticleCategory(article) {
  const text = `${article.title || ''} ${article.summary || ''}`;

  let bestCategory = null;
  let bestScore = 0;

  for (const category of CATEGORY_RULES) {
    const score = category.keywords.reduce(
      (total, pattern) => total + (pattern.test(text) ? 1 : 0),
      0,
    );

    if (score > bestScore) {
      bestScore = score;
      bestCategory = category.name;
    }
  }

  if (bestCategory) return bestCategory;

  const original = String(article.category || '').trim();

  if (original && original.toLowerCase() !== 'world') {
    return original;
  }

  return 'World';
}

async function sourceId(name, type, meta = {}) {
  const result = await pool.query(
    `INSERT INTO sources (
       name, source_type, website_url, country_code,
       language_code, terms_url
     )
     VALUES ($1, $2, $3, $4, $5, $6)
     ON CONFLICT (name, source_type)
     DO UPDATE SET enabled = true
     RETURNING id`,
    [
      name,
      type,
      meta.websiteUrl || null,
      meta.countryCode || null,
      meta.languageCode || null,
      meta.termsUrl || null,
    ],
  );

  return result.rows[0].id;
}

async function saveArticles(source, items) {
  let saved = 0;

  for (const article of items) {
    if (!article.title || !article.url) continue;

    const category = classifyArticleCategory(article);

    const result = await pool.query(
      `INSERT INTO articles (
         source_id, provider_item_id, title, summary,
         canonical_url, image_url, author, language_code,
         category, country_code, published_at, raw_metadata
       )
       VALUES (
         $1, $2, $3, $4, $5, $6, $7, $8,
         $9, $10, $11, $12
       )
       ON CONFLICT DO NOTHING`,
      [
        source,
        article.providerItemId,
        article.title,
        article.summary,
        article.url,
        article.imageUrl,
        article.author,
        article.languageCode,
        category,
        article.countryCode,
        article.publishedAt ? new Date(article.publishedAt) : null,
        JSON.stringify({
          ingestedBy: 'worldpulse',
          categoryMethod: 'keyword-classification',
        }),
      ],
    );

    saved += result.rowCount;
  }

  return saved;
}

async function saveEvents(source, items) {
  let saved = 0;

  for (const event of items) {
    const result = await pool.query(
      `INSERT INTO events (
         source_id, provider_item_id, title, description,
         category, organizer, image_url, event_url,
         starts_at, ends_at, timezone, is_online,
         venue_name, address, country_code, city
       )
       VALUES (
         $1, $2, $3, $4, $5, $6, $7, $8,
         $9, $10, $11, $12, $13, $14, $15, $16
       )
       ON CONFLICT (source_id, provider_item_id)
       DO NOTHING`,
      [
        source,
        event.providerItemId,
        event.title,
        event.description,
        event.category,
        event.organizer,
        event.imageUrl,
        event.eventUrl,
        event.startsAt,
        event.endsAt,
        event.timezone,
        event.isOnline,
        event.venueName,
        event.address,
        event.countryCode,
        event.city,
      ],
    );

    saved += result.rowCount;
  }

  return saved;
}

async function runProvider(name, type, fetchItems, meta = {}) {
  const sid = await sourceId(name, type, meta);

  const run = await pool.query(
    'INSERT INTO ingestion_runs(source_id) VALUES($1) RETURNING id',
    [sid],
  );

  const runId = run.rows[0].id;

  try {
    const items = await fetchItems();

    const saved =
      type === 'events'
        ? await saveEvents(sid, items)
        : await saveArticles(sid, items);

    await pool.query(
      `UPDATE ingestion_runs
       SET finished_at = now(),
           status = 'success',
           items_seen = $2,
           items_saved = $3
       WHERE id = $1`,
      [runId, items.length, saved],
    );

    await pool.query(
      `UPDATE sources
       SET last_success_at = now(),
           last_error = NULL
       WHERE id = $1`,
      [sid],
    );

    console.log(`${name}: saw ${items.length}, saved ${saved}`);
  } catch (error) {
    const message = String(error.message).slice(0, 1000);

    await pool.query(
      `UPDATE ingestion_runs
       SET finished_at = now(),
           status = 'failed',
           error_message = $2
       WHERE id = $1`,
      [runId, message],
    );

    await pool.query(
      'UPDATE sources SET last_error = $2 WHERE id = $1',
      [sid, message],
    );

    console.error(`${name} ingestion failed:`, error.message);
  }
}

export async function runIngestion() {
  for (const feed of rssConfig()) {
    if (!feed.name || !feed.url) continue;

    await runProvider(
      feed.name,
      'rss',
      () => fetchRssFeed(feed),
      feed,
    );
  }

  if (process.env.GNEWS_API_KEY) {
    await runProvider(
      'GNews',
      'publisher',
      fetchGNews,
      { websiteUrl: 'https://gnews.io' },
    );
  }

  if (process.env.EVENTBRITE_PRIVATE_TOKEN) {
    await runProvider(
      'Eventbrite',
      'events',
      fetchEventbrite,
      { websiteUrl: 'https://www.eventbrite.com' },
    );
  }
}

if (import.meta.url === `file://${process.argv[1]}`) {
  try {
    await runIngestion();
  } finally {
    await pool.end();
  }
}

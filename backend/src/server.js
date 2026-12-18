
import 'dotenv/config';
import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import rateLimit from 'express-rate-limit';

import health from './routes/health.js';
import auth from './routes/auth.js';
import feed from './routes/feed.js';
import events from './routes/events.js';
import trends from './routes/trends.js';
import bookmarks from './routes/bookmarks.js';
import preferences from './routes/preferences.js';

import { runIngestion } from './ingest/run.js';

// Validate required environment variables
if (
  !process.env.JWT_ACCESS_SECRET ||
  process.env.JWT_ACCESS_SECRET.length < 32
) {
  throw new Error(
    'JWT_ACCESS_SECRET must be at least 32 characters.'
  );
}

const app = express();

app.disable('x-powered-by');

// IMPORTANT: Render runs behind a reverse proxy.
// Set this before rate limiting.
app.set('trust proxy', 1);

app.use(helmet());

// CORS
const origins = (process.env.CORS_ORIGIN || '')
  .split(',')
  .map((x) => x.trim())
  .filter(Boolean);

app.use(
  cors({
    origin: origins.length ? origins : false,
  })
);

app.use(express.json({ limit: '1mb' }));

// General API rate limit
app.use(
  '/api/',
  rateLimit({
    windowMs: 60 * 1000,
    limit: 120,
    standardHeaders: true,
    legacyHeaders: false,
  })
);

// Root endpoint
app.get('/', (_req, res) => {
  res.json({
    name: 'WorldPulse API',
    version: '1.0.0',
    status: 'running',
  });
});

// Health
app.use('/api/v1/health', health);

// Authentication
app.use(
  '/api/v1/auth',
  rateLimit({
    windowMs: 15 * 60 * 1000,
    limit: 20,
    standardHeaders: true,
    legacyHeaders: false,
  }),
  auth
);

// Main application routes
app.use('/api/v1/feed', feed);
app.use('/api/v1/events', events);
app.use('/api/v1/trends', trends);
app.use('/api/v1/bookmarks', bookmarks);
app.use('/api/v1/preferences', preferences);

// Not found
app.use((req, res) => {
  res.status(404).json({
    error: {
      code: 'NOT_FOUND',
      message: `Route not found: ${req.method} ${req.originalUrl}`,
    },
  });
});

// Global error handler
app.use((err, _req, res, _next) => {
  console.error('API Error:', err);

  res.status(500).json({
    error: {
      code: 'INTERNAL_ERROR',
      message: 'Something went wrong.',
    },
  });
});

const port = Number(process.env.PORT || 4000);

app.listen(port, () => {
  console.log(`WorldPulse API listening on ${port}`);

  const interval =
    Math.max(
      5,
      Number(process.env.INGESTION_INTERVAL_MINUTES || 30)
    ) * 60 * 1000;

  if (process.env.RUN_INGESTION_IN_API === 'true') {
    console.log('News ingestion is enabled.');

    runIngestion().catch((error) => {
      console.error('Initial ingestion failed:', error);
    });

    setInterval(() => {
      runIngestion().catch((error) => {
        console.error('Scheduled ingestion failed:', error);
      });
    }, interval);
  } else {
    console.log(
      'News ingestion is disabled. Set RUN_INGESTION_IN_API=true to enable it.'
    );
  }
});

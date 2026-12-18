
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

// -----------------------------------------------------------------------------
// ENVIRONMENT VALIDATION
// -----------------------------------------------------------------------------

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

// Render uses a reverse proxy.
// This must be configured before express-rate-limit.
app.set('trust proxy', 1);

// -----------------------------------------------------------------------------
// SECURITY AND MIDDLEWARE
// -----------------------------------------------------------------------------

app.use(helmet());

const origins = (process.env.CORS_ORIGIN || '')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);

app.use(
  cors({
    origin: origins.length > 0 ? origins : false,
  })
);

app.use(express.json({ limit: '1mb' }));

// -----------------------------------------------------------------------------
// REQUEST LOGGING
// -----------------------------------------------------------------------------

app.use((req, res, next) => {
  const startedAt = Date.now();

  console.log(
    `[API REQUEST] ${req.method} ${req.originalUrl}`
  );

  res.on('finish', () => {
    console.log(
      `[API RESPONSE] ${req.method} ${req.originalUrl} - ${res.statusCode} - ${Date.now() - startedAt}ms`
    );
  });

  next();
});

// -----------------------------------------------------------------------------
// RATE LIMITING
// -----------------------------------------------------------------------------

app.use(
  '/api/',
  rateLimit({
    windowMs: 60 * 1000,
    limit: 120,
    standardHeaders: true,
    legacyHeaders: false,
  })
);

// -----------------------------------------------------------------------------
// ROOT
// -----------------------------------------------------------------------------

app.get('/', (_req, res) => {
  res.json({
    name: 'WorldPulse API',
    version: '1.0.0',
    status: 'running',
  });
});

// -----------------------------------------------------------------------------
// API ROUTES
// -----------------------------------------------------------------------------

app.use('/api/v1/health', health);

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

app.use('/api/v1/feed', feed);
app.use('/api/v1/events', events);
app.use('/api/v1/trends', trends);
app.use('/api/v1/bookmarks', bookmarks);
app.use('/api/v1/preferences', preferences);

// -----------------------------------------------------------------------------
// NOT FOUND
// -----------------------------------------------------------------------------

app.use((req, res) => {
  res.status(404).json({
    error: {
      code: 'NOT_FOUND',
      message: `Route not found: ${req.method} ${req.originalUrl}`,
    },
  });
});

// -----------------------------------------------------------------------------
// GLOBAL ERROR HANDLER
// -----------------------------------------------------------------------------

app.use((err, _req, res, _next) => {
  console.error('[API ERROR]', err);

  res.status(500).json({
    error: {
      code: 'INTERNAL_ERROR',
      message: 'Something went wrong.',
    },
  });
});

// -----------------------------------------------------------------------------
// SERVER START
// -----------------------------------------------------------------------------

const port = Number(process.env.PORT || 4000);

app.listen(port, () => {
  console.log('======================================');
  console.log('WorldPulse API started successfully');
  console.log(`Port: ${port}`);
  console.log(`Environment: ${process.env.NODE_ENV || 'development'}`);
  console.log('======================================');

  const interval =
    Math.max(
      5,
      Number(process.env.INGESTION_INTERVAL_MINUTES || 30)
    ) * 60 * 1000;

  if (process.env.RUN_INGESTION_IN_API === 'true') {
    console.log('[INGESTION] Automatic ingestion enabled.');

    runIngestion().catch((error) => {
      console.error('[INGESTION] Initial ingestion failed:', error);
    });

    setInterval(() => {
      console.log('[INGESTION] Starting scheduled ingestion...');

      runIngestion().catch((error) => {
        console.error('[INGESTION] Scheduled ingestion failed:', error);
      });
    }, interval);
  } else {
    console.log(
      '[INGESTION] Disabled. Set RUN_INGESTION_IN_API=true to enable.'
    );
  }
});

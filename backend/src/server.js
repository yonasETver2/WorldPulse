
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

// -----------------------------------------------------------------------------
// EXPRESS APPLICATION
// -----------------------------------------------------------------------------

const app = express();

// Render reverse proxy configuration.
// Trust the first proxy hop for client IP detection.
app.set('trust proxy', 1);

console.log(
  'Express trust proxy:',
  app.get('trust proxy')
);

app.disable('x-powered-by');

app.use(helmet());

// -----------------------------------------------------------------------------
// CORS
// -----------------------------------------------------------------------------

const origins = (process.env.CORS_ORIGIN || '')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);

app.use(
  cors({
    origin: origins.length ? origins : false,
  })
);

// -----------------------------------------------------------------------------
// BODY PARSER
// -----------------------------------------------------------------------------

app.use(
  express.json({
    limit: '1mb',
  })
);

// -----------------------------------------------------------------------------
// GENERAL API RATE LIMIT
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
// ROOT ENDPOINT
// -----------------------------------------------------------------------------

app.get('/', (_req, res) => {
  res.json({
    name: 'WorldPulse API',
    version: '1.0.0',
    status: 'running',
  });
});

// -----------------------------------------------------------------------------
// HEALTH
// -----------------------------------------------------------------------------

app.use(
  '/api/v1/health',
  health
);

// -----------------------------------------------------------------------------
// AUTHENTICATION
// -----------------------------------------------------------------------------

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

// -----------------------------------------------------------------------------
// CONTENT ROUTES
// -----------------------------------------------------------------------------

app.use('/api/v1/feed', feed);

app.use('/api/v1/events', events);

app.use('/api/v1/trends', trends);

app.use('/api/v1/bookmarks', bookmarks);

app.use('/api/v1/preferences', preferences);

// -----------------------------------------------------------------------------
// JSON 404 HANDLER
// -----------------------------------------------------------------------------

app.use((req, res) => {
  res.status(404).json({
    error: {
      code: 'ROUTE_NOT_FOUND',
      message: `API route not found: ${req.method} ${req.originalUrl}`,
    },
  });
});

// -----------------------------------------------------------------------------
// GLOBAL ERROR HANDLER
// -----------------------------------------------------------------------------

app.use((err, _req, res, _next) => {
  console.error('API Error:', err);

  if (res.headersSent) {
    return;
  }

  const status = Number(err.status || err.statusCode || 500);

  res.status(
    status >= 400 && status < 600 ? status : 500
  ).json({
    error: {
      code: err.code || 'INTERNAL_ERROR',
      message:
        status >= 500
          ? 'Something went wrong on the server.'
          : err.message || 'Request failed.',
    },
  });
});

// -----------------------------------------------------------------------------
// START SERVER
// -----------------------------------------------------------------------------

const port = Number(process.env.PORT || 4000);

app.listen(port, () => {
  console.log('----------------------------------------');
  console.log('WorldPulse API started successfully');
  console.log('Express trust proxy:', app.get('trust proxy'));
  console.log('Port:', port);
  console.log('Environment:', process.env.NODE_ENV || 'development');
  console.log('----------------------------------------');

  const interval =
    Math.max(
      5,
      Number(process.env.INGESTION_INTERVAL_MINUTES || 30)
    ) * 60 * 1000;

  if (process.env.RUN_INGESTION_IN_API === 'true') {
    console.log('Automatic news ingestion enabled.');

    runIngestion().catch((error) => {
      console.error(
        'Initial ingestion failed:',
        error
      );
    });

    setInterval(() => {
      runIngestion().catch((error) => {
        console.error(
          'Scheduled ingestion failed:',
          error
        );
      });
    }, interval);
  } else {
    console.log('Automatic news ingestion is disabled.');
  }
});

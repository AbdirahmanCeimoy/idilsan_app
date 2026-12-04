import express, { Express, Request, Response } from 'express';
import cors from 'cors';
import helmet from 'helmet';
import morgan from 'morgan';
import rateLimit from 'express-rate-limit';
import path from 'path';

import { env } from './config/env';
import { testConnection, closeDatabase } from './config/database';
import routes from './routes';
import { errorHandler, notFoundHandler } from './middleware/errorHandler';

const app: Express = express();

// ============================================================
// SECURITY + PARSING
// ============================================================
app.use(helmet());
// In development: accept any localhost origin so Flutter web / Android emulator / iOS sim
// can all talk to the API without having to list every port in .env.
// In production: strict allowlist from env.
const corsOrigin =
  env.nodeEnv === 'development'
    ? /^http:\/\/(localhost|127\.0\.0\.1|10\.0\.2\.2):\d+$/
    : env.corsOrigins;
app.use(
  cors({
    origin: corsOrigin,
    credentials: true,
  })
);
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true, limit: '10mb' }));
app.use(morgan(env.nodeEnv === 'production' ? 'combined' : 'dev'));

// ============================================================
// RATE LIMITING (per IP)
// ============================================================
const limiter = rateLimit({
  windowMs: env.rateLimit.windowMs,
  max: env.rateLimit.maxRequests,
  standardHeaders: true,
  legacyHeaders: false,
});
app.use('/api', limiter);

// ============================================================
// PUBLIC ROUTES
// ============================================================
app.get('/', (_req: Request, res: Response) => {
  res.json({
    name: 'Idilsan API',
    version: '0.1.0',
    status: 'running',
    environment: env.nodeEnv,
    docs: '/api',
  });
});

app.get('/health', (_req: Request, res: Response) => {
  res.json({
    status: 'ok',
    timestamp: new Date().toISOString(),
    uptime: process.uptime(),
  });
});

// ============================================================
// STATIC UPLOADS (served without auth so URLs can be embedded)
// ============================================================
app.use(
  '/uploads',
  express.static(path.resolve(process.cwd(), 'uploads'), {
    maxAge: '30d',
    fallthrough: false,
  })
);

// ============================================================
// API ROUTES
// ============================================================
app.use('/api', routes);

// ============================================================
// 404 + ERROR HANDLING (must be last)
// ============================================================
app.use(notFoundHandler);
app.use(errorHandler);

// ============================================================
// START
// ============================================================
async function start() {
  const dbConnected = await testConnection();

  if (!dbConnected && env.nodeEnv === 'production') {
    console.error('Cannot start without database in production');
    process.exit(1);
  }

  const server = app.listen(env.port, () => {
    console.log('');
    console.log('===========================================');
    console.log(`  Idilsan Backend API`);
    console.log(`  Environment: ${env.nodeEnv}`);
    console.log(`  Port:        ${env.port}`);
    console.log(`  URL:         http://localhost:${env.port}`);
    console.log(`  Health:      http://localhost:${env.port}/health`);
    console.log(`  API:         http://localhost:${env.port}/api`);
    console.log('===========================================');
    console.log('');
  });

  const shutdown = async (signal: string) => {
    console.log(`\n${signal} received. Shutting down...`);
    server.close(async () => {
      await closeDatabase();
      process.exit(0);
    });
  };

  process.on('SIGTERM', () => shutdown('SIGTERM'));
  process.on('SIGINT', () => shutdown('SIGINT'));
}

start().catch((err) => {
  console.error('Failed to start server:', err);
  process.exit(1);
});

export default app;

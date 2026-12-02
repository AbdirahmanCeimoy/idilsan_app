import dotenv from 'dotenv';
import path from 'path';

dotenv.config({ path: path.resolve(process.cwd(), '.env') });

interface EnvConfig {
  nodeEnv: 'development' | 'production' | 'test';
  port: number;
  apiUrl: string;
  databaseUrl: string;
  jwt: {
    secret: string;
    expiresIn: string;
  };
  bcryptRounds: number;
  corsOrigins: string[];
  rateLimit: {
    windowMs: number;
    maxRequests: number;
  };
  supabase: {
    url: string;
    anonKey: string;
    serviceKey: string;
  };
  evc: {
    apiUrl: string;
    merchantId: string;
    apiKey: string;
  };
  hormuud: {
    apiUrl: string;
    merchantId: string;
    apiKey: string;
  };
  africasTalking: {
    username: string;
    apiKey: string;
    senderId: string;
  };
  firebase: {
    projectId: string;
    serverKey: string;
  };
}

function required(key: string, fallback?: string): string {
  const value = process.env[key] ?? fallback;
  if (!value) {
    throw new Error(`Missing required environment variable: ${key}`);
  }
  return value;
}

export const env: EnvConfig = {
  nodeEnv: (process.env.NODE_ENV as EnvConfig['nodeEnv']) ?? 'development',
  port: parseInt(process.env.PORT ?? '3000', 10),
  apiUrl: process.env.API_URL ?? 'http://localhost:3000',
  databaseUrl: required('DATABASE_URL'),
  jwt: {
    secret: required('JWT_SECRET'),
    expiresIn: process.env.JWT_EXPIRES_IN ?? '7d',
  },
  bcryptRounds: parseInt(process.env.BCRYPT_ROUNDS ?? '10', 10),
  corsOrigins: (process.env.CORS_ORIGINS ?? 'http://localhost:3000').split(','),
  rateLimit: {
    windowMs: parseInt(process.env.RATE_LIMIT_WINDOW_MS ?? '60000', 10),
    maxRequests: parseInt(process.env.RATE_LIMIT_MAX_REQUESTS ?? '100', 10),
  },
  supabase: {
    url: process.env.SUPABASE_URL ?? '',
    anonKey: process.env.SUPABASE_ANON_KEY ?? '',
    serviceKey: process.env.SUPABASE_SERVICE_KEY ?? '',
  },
  evc: {
    apiUrl: process.env.EVC_API_URL ?? '',
    merchantId: process.env.EVC_MERCHANT_ID ?? '',
    apiKey: process.env.EVC_API_KEY ?? '',
  },
  hormuud: {
    apiUrl: process.env.HORMUUD_API_URL ?? '',
    merchantId: process.env.HORMUUD_MERCHANT_ID ?? '',
    apiKey: process.env.HORMUUD_API_KEY ?? '',
  },
  africasTalking: {
    username: process.env.AT_USERNAME ?? 'sandbox',
    apiKey: process.env.AT_API_KEY ?? '',
    senderId: process.env.AT_SENDER_ID ?? 'IDILSAN',
  },
  firebase: {
    projectId: process.env.FIREBASE_PROJECT_ID ?? '',
    serverKey: process.env.FIREBASE_SERVER_KEY ?? '',
  },
};

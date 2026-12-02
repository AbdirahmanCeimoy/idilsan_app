import { Pool, PoolConfig } from 'pg';
import { env } from './env';

const isRemoteDb =
  !env.databaseUrl.includes('localhost') &&
  !env.databaseUrl.includes('127.0.0.1');

const poolConfig: PoolConfig = {
  connectionString: env.databaseUrl,
  max: 20,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 10000,
  ssl: isRemoteDb ? { rejectUnauthorized: false } : false,
};

export const pool = new Pool(poolConfig);

pool.on('error', (err) => {
  console.error('Unexpected PostgreSQL pool error:', err);
});

export async function testConnection(): Promise<boolean> {
  try {
    const client = await pool.connect();
    const result = await client.query('SELECT NOW() as time');
    client.release();
    console.log(`✓ Database connected: ${result.rows[0].time}`);
    return true;
  } catch (error) {
    console.error('✗ Database connection failed:', error);
    return false;
  }
}

export async function closeDatabase(): Promise<void> {
  await pool.end();
  console.log('✓ Database connections closed');
}

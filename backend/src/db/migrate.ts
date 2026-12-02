import fs from 'fs';
import path from 'path';
import { pool, testConnection, closeDatabase } from '../config/database';

async function ensureMigrationsTable(): Promise<void> {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS schema_migrations (
      id          SERIAL PRIMARY KEY,
      filename    VARCHAR(255) NOT NULL UNIQUE,
      executed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    )
  `);
}

async function getExecutedMigrations(): Promise<Set<string>> {
  const result = await pool.query<{ filename: string }>(
    'SELECT filename FROM schema_migrations ORDER BY id'
  );
  return new Set(result.rows.map((r) => r.filename));
}

async function runMigration(filename: string, sql: string): Promise<void> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query(sql);
    await client.query(
      'INSERT INTO schema_migrations (filename) VALUES ($1)',
      [filename]
    );
    await client.query('COMMIT');
    console.log(`  ✓ ${filename}`);
  } catch (error) {
    await client.query('ROLLBACK');
    console.error(`  ✗ ${filename} failed:`);
    throw error;
  } finally {
    client.release();
  }
}

async function migrate(): Promise<void> {
  console.log('');
  console.log('Running migrations...');
  console.log('');

  const connected = await testConnection();
  if (!connected) {
    throw new Error('Cannot connect to database');
  }

  await ensureMigrationsTable();

  const migrationsDir = path.join(__dirname, 'migrations');
  const files = fs
    .readdirSync(migrationsDir)
    .filter((f) => f.endsWith('.sql'))
    .sort();

  const executed = await getExecutedMigrations();
  const pending = files.filter((f) => !executed.has(f));

  if (pending.length === 0) {
    console.log('  Nothing to do — database is up to date.');
    console.log('');
    return;
  }

  console.log(`  ${pending.length} pending migration(s):`);
  console.log('');

  for (const filename of pending) {
    const filepath = path.join(migrationsDir, filename);
    const sql = fs.readFileSync(filepath, 'utf8');
    await runMigration(filename, sql);
  }

  console.log('');
  console.log(`✓ Applied ${pending.length} migration(s)`);
  console.log('');
}

migrate()
  .then(async () => {
    await closeDatabase();
    process.exit(0);
  })
  .catch(async (err) => {
    console.error('');
    console.error('Migration failed:', err.message);
    console.error('');
    await closeDatabase();
    process.exit(1);
  });

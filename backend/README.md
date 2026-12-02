# Idilsan Backend

Node.js + Express + TypeScript + PostgreSQL

## Setup

```bash
# 1. Install dependencies
npm install

# 2. Copy env file
cp .env.example .env

# 3. Edit .env — set DATABASE_URL and JWT_SECRET

# 4. Run dev server
npm run dev
```

Server runs at `http://localhost:3000`.

## Scripts

- `npm run dev` — Start dev server with hot reload
- `npm run build` — Compile TypeScript to dist/
- `npm start` — Run production build
- `npm run db:migrate` — Run SQL migrations
- `npm run db:seed` — Seed sample data

## Project Structure

```
backend/
├── src/
│   ├── config/         Env + database config
│   ├── controllers/    Request handlers
│   ├── routes/         API routes
│   ├── middleware/     Auth, validation, errors
│   ├── services/       Business logic
│   ├── utils/          Helpers
│   ├── types/          TypeScript interfaces
│   ├── db/
│   │   └── migrations/ SQL schema files
│   └── index.ts        Entry point
├── .env.example
├── .gitignore
├── package.json
└── tsconfig.json
```

## Database

PostgreSQL. Start locally OR use Supabase.

### Local PostgreSQL (Windows)

1. Download: https://www.postgresql.org/download/windows/
2. Install (remember password you set)
3. Create database:
   ```bash
   createdb -U postgres idilsan
   ```
4. Update `.env`:
   ```
   DATABASE_URL=postgresql://postgres:YOUR_PASSWORD@localhost:5432/idilsan
   ```

### Supabase (later)

1. Create project at https://supabase.com
2. Copy connection string from Settings → Database
3. Paste into `.env` → `DATABASE_URL`

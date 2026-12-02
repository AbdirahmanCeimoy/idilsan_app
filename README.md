# IDILSAN

**Construction materials marketplace and equipment rental platform for Mogadishu, Somalia.**

IDILSAN connects construction sites with verified suppliers of cement, steel, aggregates, and finishing materials, plus heavy equipment rentals (excavators, loaders, mixers, generators, cranes) with operators included. Orders, deliveries, rentals, and payments run through a single mobile app in English and Af-Soomaali, with a Node.js backend and a PostgreSQL database.

The product targets contractors, project engineers, and site foremen who today manage material sourcing and equipment hire through phone calls, WhatsApp, and in-person visits across scattered yards.

## What's inside

```
idilsan/
├── mobile/         Flutter app (iOS, Android, Web) — Dart + Riverpod
├── backend/        Node.js + Express + TypeScript REST API
├── docs/           UI design references
└── README.md
```

## Tech stack

**Mobile**
- Flutter 3.44 / Dart 3.12
- Riverpod for state management
- Dio for HTTP with auth interceptor and 401 refresh
- Centralized light + dark theme via Flutter `ThemeExtension`
- Full English / Af-Soomaali localization

**Backend**
- Node.js + Express + TypeScript
- PostgreSQL (Supabase session pooler in dev and prod)
- JWT authentication with refresh tokens
- Zod for request validation
- Service / controller / routes layering per feature

**Planned integrations**
- Hormuud + EVC Plus for mobile money
- Africa's Talking for SMS OTP
- Cloudflare R2 or Supabase Storage for media

## Feature surface

**Marketplace**
- Browse construction materials by category (cement, steel, aggregates, finishing)
- Product details with specs, stock, and shop info
- Cart, addresses, checkout, order history

**Equipment rentals**
- Heavy equipment catalog (excavators, loaders, mixers, generators, cranes)
- Operator-included rentals with daily / weekly pricing
- Rental orders separate from product orders

**Member lifecycle**
- Phone + password auth
- Profile and addresses
- Notifications

## Running it locally

### Backend

```bash
cd backend
npm install
cp .env.example .env
# Fill DATABASE_URL and JWT_SECRET in .env
npm run dev
```

The API listens on `http://localhost:3000`. A Postman collection lives at `backend/postman/Idilsan.postman_collection.json`.

### Mobile

```bash
cd mobile
flutter pub get
flutter run -d chrome          # or -d <device_id> for iOS / Android
```

For the device_preview iPhone/Android frame, the app auto-enables it in debug builds.

## Status

- Backend: auth, catalog, cart, orders, rentals, payments, reviews, notifications — wired and covered by Postman flows.
- Mobile: auth, home, catalog, product details, cart, checkout, rentals, orders, light + dark theme, English + Somali.
- Admin dashboard: planned (Next.js).

## Team

- **CEO:** Business, vendor onboarding, operations.
- **CTO / Full stack:** Abdirahman B. Abdullahi (Ceymoy).

## License

Proprietary. All rights reserved.

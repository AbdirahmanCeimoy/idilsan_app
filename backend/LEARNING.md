# Learning Guide — Idilsan Backend

Dukumeenkan wuxuu kaa caawinayaa inaad fahanto:
- Sida code-ka loo soo diyaariyay
- Sida feature cusub la daro
- Sababta design choices la sameeyay

---

## Layer Architecture

```
┌──────────────────────────────────────┐
│  CLIENT (Postman / Mobile app)       │
└──────────────┬───────────────────────┘
               ↓
┌──────────────────────────────────────┐
│  ROUTES         (URL → handler map)  │   routes/auth.routes.ts
└──────────────┬───────────────────────┘
               ↓
┌──────────────────────────────────────┐
│  MIDDLEWARE     (validate, auth)     │   middleware/*.ts
└──────────────┬───────────────────────┘
               ↓
┌──────────────────────────────────────┐
│  CONTROLLER     (thin — 10 lines)    │   controllers/auth.controller.ts
│  • Extract from req                  │
│  • Call service                      │
│  • Return response                   │
└──────────────┬───────────────────────┘
               ↓
┌──────────────────────────────────────┐
│  SERVICE        (business logic)     │   services/auth.service.ts
│  • Password hashing                  │
│  • OTP generation                    │
│  • Token issuing                     │
└──────────────┬───────────────────────┘
               ↓
┌──────────────────────────────────────┐
│  DB QUERIES     (SQL only)           │   db/queries/user.queries.ts
└──────────────┬───────────────────────┘
               ↓
┌──────────────────────────────────────┐
│  POSTGRESQL                          │
└──────────────────────────────────────┘
```

### Why Separate Layers?

**One rule:** Each file has ONE job.

- Need to change validation? → `controllers/auth.controller.ts`
- Need to change SQL? → `db/queries/user.queries.ts`
- Need to change business logic? → `services/auth.service.ts`
- Need to add new URL? → `routes/auth.routes.ts`

You never need to search across the whole codebase for a change.

---

## Folder Walkthrough

```
src/
├── config/         Setup: env vars, database pool
├── types/          TypeScript interfaces matching DB tables
├── utils/          Pure helpers (no Express, no DB)
│   ├── apiError.ts        → Custom error class with status codes
│   ├── apiResponse.ts     → Standard JSON response shape
│   ├── asyncHandler.ts    → Wraps async handlers for error handling
│   ├── jwt.ts             → Sign + verify tokens
│   └── otp.ts             → Generate OTP codes
├── middleware/     Express middleware (reusable filters)
│   ├── errorHandler.ts    → Global error → JSON
│   ├── validate.ts        → Zod schema validation
│   └── auth.ts            → JWT check + role check
├── db/
│   ├── migrations/        SQL files (version-controlled schema)
│   ├── queries/           SQL query functions
│   └── migrate.ts         Migration runner
├── services/       Business logic (no Express knowledge)
├── controllers/    Thin handlers (Express only)
├── routes/         URL mappings
└── index.ts        App bootstrap
```

---

## How to Add a New Feature (e.g., Shops)

Follow this order:

### 1. Query file — `src/db/queries/shop.queries.ts`
```typescript
import { pool } from '../../config/database';
import { Shop } from '../../types/database';

export async function createShop(input: {...}): Promise<Shop> {
  const result = await pool.query<Shop>(
    `INSERT INTO shops (owner_id, name, phone, city) VALUES ($1, $2, $3, $4) RETURNING *`,
    [input.ownerId, input.name, input.phone, input.city]
  );
  return result.rows[0];
}

export async function listShops(): Promise<Shop[]> { ... }
export async function findShopById(id: string): Promise<Shop | null> { ... }
```

### 2. Service file — `src/services/shop.service.ts`
```typescript
import { ApiError } from '../utils/apiError';
import * as shopDb from '../db/queries/shop.queries';

export async function registerShop(ownerId: string, input: {...}) {
  // Business rules here
  const existing = await shopDb.findShopByOwner(ownerId);
  if (existing) throw ApiError.conflict('You already have a shop');
  return shopDb.createShop({ ownerId, ...input });
}
```

### 3. Controller file — `src/controllers/shop.controller.ts`
```typescript
import { Request, Response } from 'express';
import { z } from 'zod';
import { ApiResponse } from '../utils/apiResponse';
import * as shopService from '../services/shop.service';

export const createSchema = z.object({
  name: z.string().min(2).max(200),
  phone: z.string().min(9),
  city: z.string().min(2),
});

export async function create(req: Request, res: Response) {
  const data = req.body as z.infer<typeof createSchema>;
  const shop = await shopService.registerShop(req.user!.id, data);
  ApiResponse.created(res, { shop });
}
```

### 4. Routes file — `src/routes/shop.routes.ts`
```typescript
import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler';
import { validate } from '../middleware/validate';
import { authenticate, requireRole } from '../middleware/auth';
import * as controller from '../controllers/shop.controller';

const router = Router();

router.post(
  '/',
  authenticate,
  requireRole('vendor'),
  validate(controller.createSchema),
  asyncHandler(controller.create)
);

export default router;
```

### 5. Register in `src/routes/index.ts`
```typescript
import shopRoutes from './shop.routes';
router.use('/shops', shopRoutes);
```

**That's it.** 5 files, each with one job. No merge conflicts across features.

---

## Testing with Postman

### 1. Import the collection
`backend/postman/Idilsan.postman_collection.json`

In Postman:
- File → Import → select the JSON
- Collection "Idilsan API" appears in sidebar

### 2. Start the backend
```bash
cd D:\idilsan\backend
npm run dev
```

### 3. Run the flow in order:

**a. Health Check** (verifies server runs)
```
GET /health → 200 { status: "ok" }
```

**b. Register**
```
POST /api/auth/register
Body: { phone: "+252611234567", name: "Test", password: "password123" }

Response: {
  success: true,
  data: {
    user: { id, phone, name, is_verified: false },
    otp: "123456"   ← dev only: Postman auto-saves to {{otp}}
  }
}
```

**c. Verify OTP**
```
POST /api/auth/verify-otp
Body: { phone: "{{phone}}", code: "{{otp}}" }

Response: {
  success: true,
  data: {
    user: { ..., is_verified: true },
    accessToken: "eyJ...",       ← auto-saved
    refreshToken: "abc123..."    ← auto-saved
  }
}
```

**d. Me (verify token works)**
```
GET /api/auth/me
Headers: Authorization: Bearer {{accessToken}}

Response: {
  success: true,
  data: { user: { id, phone, role } }
}
```

**e. Login** (returns new tokens)
```
POST /api/auth/login
Body: { phone: "{{phone}}", password: "{{password}}" }
```

**f. Refresh** (get new access token when expired)
```
POST /api/auth/refresh
Body: { refreshToken: "{{refreshToken}}" }
```

**g. Logout** (revokes refresh token)
```
POST /api/auth/logout
Body: { refreshToken: "{{refreshToken}}" }
```

---

## Response Shape (All Endpoints)

### Success
```json
{
  "success": true,
  "data": { ... },
  "message": "optional"
}
```

### Validation Error (400)
```json
{
  "success": false,
  "error": "Validation failed",
  "details": {
    "fields": {
      "phone": "Invalid Somali phone number",
      "password": "String must contain at least 6 character(s)"
    }
  }
}
```

### Known Error (ApiError)
```json
{
  "success": false,
  "error": "Phone number already registered"
}
```

### Unknown Error (500)
```json
{
  "success": false,
  "error": "Internal server error"
}
```

---

## Phone Number Format

Users can enter either:
- `+252611234567` (E.164 international format)
- `0611234567` (local Somali format)

Both are normalized to `+252611234567` before saving.

Country code **+252** = Somalia.

---

## Password Rules

- Minimum: 6 characters (configurable in `controllers/auth.controller.ts`)
- Hashed with bcrypt, cost = 10 (configurable via `BCRYPT_ROUNDS` env var)

---

## JWT Token Strategy

- **Access token:** 15 min — sent in `Authorization: Bearer <token>` header
- **Refresh token:** 30 days — opaque random string, stored hashed in DB
- **Rotation:** Every refresh revokes the old refresh token and issues a new one
- **Revocation:** Logout marks the refresh token as revoked in DB

---

## OTP Flow

1. User registers → OTP generated (6 digits) + stored in `otp_codes` table
2. OTP expires after 10 minutes
3. Max 5 wrong attempts before invalidation
4. On success, OTP marked as used + user marked as verified
5. **Dev mode:** OTP returned in response for easy testing
6. **Prod mode:** OTP sent via SMS (Africa's Talking — add later)

---

## Common Tasks

### Add a new environment variable
1. Add to `.env.example` (document it)
2. Add to `.env` (fill real value)
3. Add to `src/config/env.ts` (parse + validate)

### Change database schema
1. Create new migration: `src/db/migrations/003_add_column.sql`
2. Run `npm run db:migrate`
3. Update `src/types/database.ts` to match

### Debug a failing test
1. Check backend terminal for logged errors
2. Check Postman "Console" (bottom-left in Postman)
3. Check SQL query — print it with `console.log` in queries file

---

## Next Features to Build

In order of dependency:

1. **Shops** — vendor registration + approval
2. **Categories** — list materials + rentals
3. **Products** — create/list/update products
4. **Rental Items** — create/list rental equipment
5. **Addresses** — user delivery addresses
6. **Cart** — add/remove cart items
7. **Orders** — checkout flow
8. **Rentals** — booking flow + late fees
9. **Payments** — EVC/Hormuud integration
10. **Reviews** — after order/rental
11. **Notifications** — push + SMS
12. **Admin** — approvals + reports

Each follows the same 5-file pattern. Build one, test it in Postman, move to the next.

import bcrypt from 'bcryptjs';
import { pool, testConnection, closeDatabase } from '../config/database';

/**
 * Seed sample data for local development:
 *   - 1 vendor user  (phone: +252611234567, password: demo1234)
 *   - 1 demo shop    (approved, Berbera Cement Supply)
 *   - 6 products     (cement, steel, blocks, tiles, pipes, paint)
 *   - 3 rental items (generator, concrete mixer, scaffolding)
 *
 * Safe to re-run — uses ON CONFLICT DO NOTHING on unique keys.
 */

async function seed(): Promise<void> {
  console.log('');
  console.log('Seeding sample data...');
  console.log('');

  const connected = await testConnection();
  if (!connected) throw new Error('Cannot connect to database');

  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // ── 1. Vendor user ──────────────────────────────────────
    const passwordHash = await bcrypt.hash('demo1234', 10);
    const userRes = await client.query<{ id: string }>(
      `INSERT INTO users (phone, email, password_hash, name, role, is_verified)
       VALUES ('+252611234567', 'demo@idilsan.com', $1, 'Demo Vendor', 'vendor', TRUE)
       ON CONFLICT (phone) DO UPDATE SET name = EXCLUDED.name
       RETURNING id`,
      [passwordHash],
    );
    const ownerId = userRes.rows[0].id;
    console.log('  ✓ user   demo@idilsan.com (password: demo1234)');

    // ── 2. Shop ─────────────────────────────────────────────
    const shopRes = await client.query<{ id: string }>(
      `INSERT INTO shops (owner_id, name, slug, description, phone, whatsapp, city, district, status, rating, total_reviews)
       VALUES ($1, 'Berbera Cement Supply', 'berbera-cement-supply',
               'Premium Berbera cement and Somali steel at fair prices.',
               '+252611234567', '+252611234567', 'Hargeisa', 'Jig-Jiga Yar',
               'approved', 4.7, 128)
       ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name
       RETURNING id`,
      [ownerId],
    );
    const shopId = shopRes.rows[0].id;
    console.log('  ✓ shop   Berbera Cement Supply');

    // Fresh-seed products & rentals for this shop so re-runs don't duplicate
    // (neither products.slug nor rental_items.slug is UNIQUE, so ON CONFLICT
    //  won't catch dupes — delete the shop's rows before reinserting).
    await client.query(`DELETE FROM products WHERE shop_id = $1`, [shopId]);
    await client.query(`DELETE FROM rental_items WHERE shop_id = $1`, [shopId]);

    // ── 3. Lookup category ids by slug ──────────────────────
    const catRes = await client.query<{ slug: string; id: string }>(
      `SELECT slug, id FROM categories`,
    );
    const cat: Record<string, string> = {};
    for (const row of catRes.rows) cat[row.slug] = row.id;

    // ── 4. Products ─────────────────────────────────────────
    const products: Array<{
      slug: string;
      name: string;
      categorySlug: string;
      price: number;
      originalPrice?: number;
      unit: string;
      stock: number;
      minOrder: number;
      condition: 'new' | 'used' | 'refurbished';
      rating: number;
      totalReviews: number;
      tags: string[];
    }> = [
      {
        slug: 'berbera-premium-cement-50kg',
        name: 'Berbera Premium Cement 50kg',
        categorySlug: 'cement',
        price: 12.5,
        originalPrice: 15.0,
        unit: 'bag',
        stock: 450,
        minOrder: 10,
        condition: 'new',
        rating: 4.8,
        totalReviews: 92,
        tags: ['cement', 'bulk'],
      },
      {
        slug: 'somali-steel-rebar-12mm',
        name: 'Somali Steel Rebar 12mm',
        categorySlug: 'steel',
        price: 8.75,
        unit: 'piece',
        stock: 1200,
        minOrder: 20,
        condition: 'new',
        rating: 4.6,
        totalReviews: 54,
        tags: ['steel', 'rebar'],
      },
      {
        slug: 'solid-concrete-block-6in',
        name: 'Solid Concrete Block 6"',
        categorySlug: 'blocks',
        price: 1.25,
        unit: 'block',
        stock: 5000,
        minOrder: 100,
        condition: 'new',
        rating: 4.5,
        totalReviews: 37,
        tags: ['block', 'concrete'],
      },
      {
        slug: 'ceramic-floor-tile-60x60',
        name: 'Ceramic Floor Tile 60x60cm',
        categorySlug: 'tiles',
        price: 5.4,
        unit: 'sqm',
        stock: 320,
        minOrder: 10,
        condition: 'new',
        rating: 4.4,
        totalReviews: 21,
        tags: ['tile', 'floor'],
      },
      {
        slug: 'pvc-pipe-4in-6m',
        name: 'PVC Pipe 4" × 6m',
        categorySlug: 'pipes',
        price: 18.0,
        unit: 'piece',
        stock: 180,
        minOrder: 5,
        condition: 'new',
        rating: 4.3,
        totalReviews: 12,
        tags: ['pipe', 'pvc'],
      },
      {
        slug: 'wall-paint-20l-white',
        name: 'Interior Wall Paint 20L — Pure White',
        categorySlug: 'paint',
        price: 42.0,
        originalPrice: 48.0,
        unit: 'bucket',
        stock: 85,
        minOrder: 1,
        condition: 'new',
        rating: 4.7,
        totalReviews: 44,
        tags: ['paint', 'interior'],
      },
    ];

    for (const p of products) {
      await client.query(
        `INSERT INTO products
           (shop_id, category_id, name, slug, price, original_price, unit,
            stock, min_order, condition, rating, total_reviews, tags, is_active)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, TRUE)`,
        [
          shopId,
          cat[p.categorySlug],
          p.name,
          p.slug,
          p.price,
          p.originalPrice ?? null,
          p.unit,
          p.stock,
          p.minOrder,
          p.condition,
          p.rating,
          p.totalReviews,
          p.tags,
        ],
      );
    }
    console.log(`  ✓ products  ${products.length} items`);

    // ── 5. Rental items ─────────────────────────────────────
    const rentals: Array<{
      slug: string;
      name: string;
      categorySlug: string;
      dailyRate: number;
      weeklyRate: number;
      deposit: number;
      quantity: number;
      condition: 'new' | 'excellent' | 'good' | 'fair';
      rating: number;
      requiresOperator: boolean;
    }> = [
      {
        slug: 'honda-generator-5kva',
        name: 'Honda Generator 5kVA',
        categorySlug: 'generators',
        dailyRate: 35,
        weeklyRate: 210,
        deposit: 100,
        quantity: 4,
        condition: 'excellent',
        rating: 4.8,
        requiresOperator: false,
      },
      {
        slug: 'concrete-mixer-350l',
        name: 'Concrete Mixer 350L',
        categorySlug: 'mixers',
        dailyRate: 45,
        weeklyRate: 270,
        deposit: 150,
        quantity: 2,
        condition: 'good',
        rating: 4.5,
        requiresOperator: false,
      },
      {
        slug: 'scaffolding-set-6m',
        name: 'Scaffolding Set — 6m',
        categorySlug: 'scaffolding',
        dailyRate: 20,
        weeklyRate: 120,
        deposit: 80,
        quantity: 10,
        condition: 'good',
        rating: 4.4,
        requiresOperator: false,
      },
    ];

    for (const r of rentals) {
      await client.query(
        `INSERT INTO rental_items
           (shop_id, category_id, name, slug, daily_rate, weekly_rate,
            deposit, quantity, condition, rating, requires_operator, is_active)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, TRUE)`,
        [
          shopId,
          cat[r.categorySlug],
          r.name,
          r.slug,
          r.dailyRate,
          r.weeklyRate,
          r.deposit,
          r.quantity,
          r.condition,
          r.rating,
          r.requiresOperator,
        ],
      );
    }
    console.log(`  ✓ rentals   ${rentals.length} items`);

    // ── 6. Demo notifications (reset + insert) ─────────────
    await client.query(`DELETE FROM notifications WHERE user_id = $1`, [ownerId]);

    const notifs: Array<{
      type: 'order_update' | 'payment' | 'rental_reminder' | 'rental_overdue' | 'review' | 'promotion' | 'system';
      title: string;
      body: string;
      data: Record<string, unknown>;
      isRead: boolean;
      hoursAgo: number;
    }> = [
      {
        type: 'order_update',
        title: 'Order delivered',
        body: 'Order #ORD-10042 has been delivered to Hodan.',
        data: { orderNumber: 'ORD-10042', status: 'delivered' },
        isRead: false,
        hoursAgo: 1,
      },
      {
        type: 'payment',
        title: 'Payment received',
        body: 'We received your payment of $320.50 (ref PAY-88231).',
        data: { paymentNumber: 'PAY-88231', amount: 320.5 },
        isRead: false,
        hoursAgo: 3,
      },
      {
        type: 'rental_reminder',
        title: 'Rental ending soon',
        body: 'Return Honda Generator 5kVA by tomorrow to avoid late fees.',
        data: { rentalNumber: 'RNT-00318' },
        isRead: false,
        hoursAgo: 8,
      },
      {
        type: 'review',
        title: 'New review on your item',
        body: 'Berbera Premium Cement 50kg received a 5-star review.',
        data: { rating: 5 },
        isRead: true,
        hoursAgo: 26,
      },
      {
        type: 'promotion',
        title: '20% off bulk steel orders',
        body: 'Flash deal — Somali Steel Rebar 12mm is 20% off until Friday.',
        data: {},
        isRead: true,
        hoursAgo: 48,
      },
      {
        type: 'system',
        title: 'Welcome to IDILSAN',
        body: 'Your shop is approved. Start adding products to reach construction buyers.',
        data: {},
        isRead: true,
        hoursAgo: 72,
      },
    ];

    for (const n of notifs) {
      await client.query(
        `INSERT INTO notifications
           (user_id, type, title, body, data, is_read, read_at, created_at)
         VALUES ($1, $2, $3, $4, $5::jsonb, $6, $7, NOW() - ($8 || ' hours')::interval)`,
        [
          ownerId,
          n.type,
          n.title,
          n.body,
          JSON.stringify(n.data),
          n.isRead,
          n.isRead ? new Date() : null,
          String(n.hoursAgo),
        ],
      );
    }
    console.log(`  ✓ notifications  ${notifs.length} items (3 unread)`);

    await client.query('COMMIT');
    console.log('');
    console.log('✓ Seed complete');
    console.log('');
    console.log('  Demo login: +252611234567 / demo1234');
    console.log('');
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

seed()
  .then(async () => {
    await closeDatabase();
    process.exit(0);
  })
  .catch(async (err) => {
    console.error('');
    console.error('Seed failed:', err.message);
    console.error('');
    await closeDatabase();
    process.exit(1);
  });

-- ============================================================
-- IDILSAN — INITIAL SCHEMA
-- Migration 001
-- ============================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";  -- for text search

-- ============================================================
-- USERS
-- ============================================================
CREATE TABLE users (
  id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  phone         VARCHAR(20) NOT NULL UNIQUE,
  email         VARCHAR(255) UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  name          VARCHAR(100) NOT NULL,
  role          VARCHAR(20) NOT NULL DEFAULT 'customer'
                CHECK (role IN ('customer', 'vendor', 'admin')),
  avatar_url    TEXT,
  is_verified   BOOLEAN NOT NULL DEFAULT FALSE,
  is_active     BOOLEAN NOT NULL DEFAULT TRUE,
  last_login_at TIMESTAMPTZ,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_users_phone ON users(phone);
CREATE INDEX idx_users_email ON users(email) WHERE email IS NOT NULL;
CREATE INDEX idx_users_role ON users(role);

-- ============================================================
-- OTP CODES (for phone verification)
-- ============================================================
CREATE TABLE otp_codes (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  phone      VARCHAR(20) NOT NULL,
  code       VARCHAR(10) NOT NULL,
  purpose    VARCHAR(30) NOT NULL
             CHECK (purpose IN ('register', 'login', 'password_reset')),
  expires_at TIMESTAMPTZ NOT NULL,
  used_at    TIMESTAMPTZ,
  attempts   INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_otp_phone_purpose ON otp_codes(phone, purpose);
CREATE INDEX idx_otp_expires_at ON otp_codes(expires_at);

-- ============================================================
-- REFRESH TOKENS (for JWT refresh)
-- ============================================================
CREATE TABLE refresh_tokens (
  id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash  VARCHAR(255) NOT NULL UNIQUE,
  expires_at  TIMESTAMPTZ NOT NULL,
  revoked_at  TIMESTAMPTZ,
  device_info JSONB,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_refresh_tokens_user ON refresh_tokens(user_id);
CREATE INDEX idx_refresh_tokens_hash ON refresh_tokens(token_hash);

-- ============================================================
-- ADDRESSES (delivery locations)
-- ============================================================
CREATE TABLE addresses (
  id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  label       VARCHAR(50) NOT NULL,
  city        VARCHAR(100) NOT NULL,
  district    VARCHAR(100),
  street      VARCHAR(255),
  landmark    VARCHAR(255),
  latitude    DECIMAL(10, 7),
  longitude   DECIMAL(10, 7),
  is_default  BOOLEAN NOT NULL DEFAULT FALSE,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_addresses_user ON addresses(user_id);

-- ============================================================
-- CATEGORIES (materials + rentals)
-- ============================================================
CREATE TABLE categories (
  id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name        VARCHAR(100) NOT NULL,
  slug        VARCHAR(100) NOT NULL UNIQUE,
  type        VARCHAR(20) NOT NULL
              CHECK (type IN ('material', 'rental')),
  icon        VARCHAR(50),
  description TEXT,
  parent_id   UUID REFERENCES categories(id) ON DELETE SET NULL,
  sort_order  INT NOT NULL DEFAULT 0,
  is_active   BOOLEAN NOT NULL DEFAULT TRUE,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_categories_type ON categories(type);
CREATE INDEX idx_categories_parent ON categories(parent_id);

-- ============================================================
-- SHOPS (vendors)
-- ============================================================
CREATE TABLE shops (
  id                   UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  owner_id             UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  name                 VARCHAR(200) NOT NULL,
  slug                 VARCHAR(200) NOT NULL UNIQUE,
  description          TEXT,
  logo_url             TEXT,
  cover_url            TEXT,
  phone                VARCHAR(20) NOT NULL,
  whatsapp             VARCHAR(20),
  email                VARCHAR(255),
  city                 VARCHAR(100) NOT NULL,
  district             VARCHAR(100),
  street               VARCHAR(255),
  latitude             DECIMAL(10, 7),
  longitude            DECIMAL(10, 7),
  business_license_url TEXT,
  status               VARCHAR(20) NOT NULL DEFAULT 'pending'
                       CHECK (status IN ('pending', 'approved', 'suspended', 'rejected')),
  commission_rate      DECIMAL(5, 2) NOT NULL DEFAULT 5.00,
  rental_commission_rate DECIMAL(5, 2) NOT NULL DEFAULT 12.00,
  plan                 VARCHAR(20) NOT NULL DEFAULT 'free'
                       CHECK (plan IN ('free', 'pro', 'premium')),
  rating               DECIMAL(3, 2) NOT NULL DEFAULT 0,
  total_reviews        INT NOT NULL DEFAULT 0,
  total_sales          DECIMAL(12, 2) NOT NULL DEFAULT 0,
  operating_hours      JSONB,
  rejection_reason     TEXT,
  approved_at          TIMESTAMPTZ,
  created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_shops_owner ON shops(owner_id);
CREATE INDEX idx_shops_status ON shops(status);
CREATE INDEX idx_shops_city ON shops(city);
CREATE INDEX idx_shops_name_trgm ON shops USING gin (name gin_trgm_ops);

-- ============================================================
-- PRODUCTS (materials for sale — new + used)
-- ============================================================
CREATE TABLE products (
  id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  shop_id         UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
  category_id     UUID NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
  name            VARCHAR(200) NOT NULL,
  slug            VARCHAR(200) NOT NULL,
  description     TEXT,
  images          TEXT[] NOT NULL DEFAULT '{}',
  price           DECIMAL(10, 2) NOT NULL CHECK (price >= 0),
  original_price  DECIMAL(10, 2) CHECK (original_price >= 0),
  unit            VARCHAR(30) NOT NULL,
  stock           INT NOT NULL DEFAULT 0 CHECK (stock >= 0),
  min_order       INT NOT NULL DEFAULT 1 CHECK (min_order >= 1),
  condition       VARCHAR(20) NOT NULL DEFAULT 'new'
                  CHECK (condition IN ('new', 'used', 'refurbished')),
  specifications  JSONB,
  tags            TEXT[] DEFAULT '{}',
  is_active       BOOLEAN NOT NULL DEFAULT TRUE,
  views           INT NOT NULL DEFAULT 0,
  total_sold      INT NOT NULL DEFAULT 0,
  rating          DECIMAL(3, 2) NOT NULL DEFAULT 0,
  total_reviews   INT NOT NULL DEFAULT 0,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_products_shop ON products(shop_id);
CREATE INDEX idx_products_category ON products(category_id);
CREATE INDEX idx_products_active ON products(is_active) WHERE is_active = TRUE;
CREATE INDEX idx_products_condition ON products(condition);
CREATE INDEX idx_products_name_trgm ON products USING gin (name gin_trgm_ops);

-- ============================================================
-- RENTAL ITEMS (equipment for rent)
-- ============================================================
CREATE TABLE rental_items (
  id                    UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  shop_id               UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
  category_id           UUID NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
  name                  VARCHAR(200) NOT NULL,
  slug                  VARCHAR(200) NOT NULL,
  description           TEXT,
  images                TEXT[] NOT NULL DEFAULT '{}',
  hourly_rate           DECIMAL(10, 2),
  daily_rate            DECIMAL(10, 2) NOT NULL CHECK (daily_rate >= 0),
  weekly_rate           DECIMAL(10, 2),
  monthly_rate          DECIMAL(10, 2),
  deposit               DECIMAL(10, 2) NOT NULL DEFAULT 0 CHECK (deposit >= 0),
  requires_operator     BOOLEAN NOT NULL DEFAULT FALSE,
  operator_fee_per_day  DECIMAL(10, 2),
  quantity              INT NOT NULL DEFAULT 1 CHECK (quantity >= 1),
  condition             VARCHAR(20) NOT NULL DEFAULT 'good'
                        CHECK (condition IN ('new', 'excellent', 'good', 'fair')),
  specifications        JSONB,
  tags                  TEXT[] DEFAULT '{}',
  delivery_available    BOOLEAN NOT NULL DEFAULT FALSE,
  delivery_fee          DECIMAL(10, 2),
  rules                 TEXT[] DEFAULT '{}',
  late_fee_per_hour     DECIMAL(10, 2) NOT NULL DEFAULT 5,
  grace_period_minutes  INT NOT NULL DEFAULT 60,
  is_active             BOOLEAN NOT NULL DEFAULT TRUE,
  rating                DECIMAL(3, 2) NOT NULL DEFAULT 0,
  total_rentals         INT NOT NULL DEFAULT 0,
  created_at            TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_rental_items_shop ON rental_items(shop_id);
CREATE INDEX idx_rental_items_category ON rental_items(category_id);
CREATE INDEX idx_rental_items_active ON rental_items(is_active) WHERE is_active = TRUE;
CREATE INDEX idx_rental_items_name_trgm ON rental_items USING gin (name gin_trgm_ops);

-- ============================================================
-- CART ITEMS (shopping cart)
-- ============================================================
CREATE TABLE cart_items (
  id                 UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id            UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  product_id         UUID REFERENCES products(id) ON DELETE CASCADE,
  rental_item_id     UUID REFERENCES rental_items(id) ON DELETE CASCADE,
  quantity           INT NOT NULL DEFAULT 1 CHECK (quantity >= 1),
  rental_start_date  TIMESTAMPTZ,
  rental_end_date    TIMESTAMPTZ,
  created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT cart_item_target CHECK (
    (product_id IS NOT NULL AND rental_item_id IS NULL) OR
    (product_id IS NULL AND rental_item_id IS NOT NULL)
  )
);

CREATE INDEX idx_cart_user ON cart_items(user_id);

-- ============================================================
-- ORDERS (material purchases)
-- ============================================================
CREATE TABLE orders (
  id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_number        VARCHAR(30) NOT NULL UNIQUE,
  customer_id         UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  shop_id             UUID NOT NULL REFERENCES shops(id) ON DELETE RESTRICT,
  subtotal            DECIMAL(10, 2) NOT NULL,
  delivery_fee        DECIMAL(10, 2) NOT NULL DEFAULT 0,
  discount            DECIMAL(10, 2) NOT NULL DEFAULT 0,
  commission          DECIMAL(10, 2) NOT NULL DEFAULT 0,
  total               DECIMAL(10, 2) NOT NULL,
  status              VARCHAR(20) NOT NULL DEFAULT 'pending'
                      CHECK (status IN ('pending', 'confirmed', 'processing', 'shipping', 'delivered', 'cancelled', 'refunded')),
  payment_status      VARCHAR(20) NOT NULL DEFAULT 'pending'
                      CHECK (payment_status IN ('pending', 'paid', 'failed', 'refunded')),
  payment_method      VARCHAR(20)
                      CHECK (payment_method IN ('evc', 'hormuud', 'cash', 'bank')),
  payment_reference   VARCHAR(255),
  delivery_address_id UUID REFERENCES addresses(id) ON DELETE SET NULL,
  delivery_date       TIMESTAMPTZ,
  notes               TEXT,
  cancellation_reason TEXT,
  cancelled_at        TIMESTAMPTZ,
  delivered_at        TIMESTAMPTZ,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_orders_customer ON orders(customer_id);
CREATE INDEX idx_orders_shop ON orders(shop_id);
CREATE INDEX idx_orders_status ON orders(status);
CREATE INDEX idx_orders_payment_status ON orders(payment_status);
CREATE INDEX idx_orders_created ON orders(created_at DESC);

-- ============================================================
-- ORDER ITEMS
-- ============================================================
CREATE TABLE order_items (
  id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_id      UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  product_id    UUID NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
  product_name  VARCHAR(200) NOT NULL,
  unit_price    DECIMAL(10, 2) NOT NULL,
  quantity      INT NOT NULL CHECK (quantity >= 1),
  subtotal      DECIMAL(10, 2) NOT NULL,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_order_items_order ON order_items(order_id);
CREATE INDEX idx_order_items_product ON order_items(product_id);

-- ============================================================
-- RENTALS (equipment bookings)
-- ============================================================
CREATE TABLE rentals (
  id                   UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  rental_number        VARCHAR(30) NOT NULL UNIQUE,
  customer_id          UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  shop_id              UUID NOT NULL REFERENCES shops(id) ON DELETE RESTRICT,
  item_id              UUID NOT NULL REFERENCES rental_items(id) ON DELETE RESTRICT,
  item_name            VARCHAR(200) NOT NULL,
  quantity             INT NOT NULL DEFAULT 1 CHECK (quantity >= 1),
  start_date           TIMESTAMPTZ NOT NULL,
  end_date             TIMESTAMPTZ NOT NULL,
  duration_days        INT NOT NULL CHECK (duration_days >= 1),
  price_per_day        DECIMAL(10, 2) NOT NULL,
  rental_fee           DECIMAL(10, 2) NOT NULL,
  deposit              DECIMAL(10, 2) NOT NULL DEFAULT 0,
  operator_fee         DECIMAL(10, 2) DEFAULT 0,
  delivery_fee         DECIMAL(10, 2) DEFAULT 0,
  commission           DECIMAL(10, 2) NOT NULL DEFAULT 0,
  total                DECIMAL(10, 2) NOT NULL,
  status               VARCHAR(20) NOT NULL DEFAULT 'pending'
                       CHECK (status IN ('pending', 'confirmed', 'active', 'returned', 'completed', 'cancelled', 'overdue')),
  payment_status       VARCHAR(20) NOT NULL DEFAULT 'pending'
                       CHECK (payment_status IN ('pending', 'deposit_paid', 'fully_paid', 'refunded')),
  payment_method       VARCHAR(20),
  pickup_location      JSONB,
  return_location      JSONB,
  condition_pickup     JSONB,
  condition_return     JSONB,
  actual_return_date   TIMESTAMPTZ,
  late_hours           DECIMAL(6, 2) DEFAULT 0,
  late_fee             DECIMAL(10, 2) DEFAULT 0,
  damage_fee           DECIMAL(10, 2) DEFAULT 0,
  refund_amount        DECIMAL(10, 2) DEFAULT 0,
  notes                TEXT,
  cancellation_reason  TEXT,
  created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT rental_dates CHECK (end_date > start_date)
);

CREATE INDEX idx_rentals_customer ON rentals(customer_id);
CREATE INDEX idx_rentals_shop ON rentals(shop_id);
CREATE INDEX idx_rentals_item ON rentals(item_id);
CREATE INDEX idx_rentals_status ON rentals(status);
CREATE INDEX idx_rentals_dates ON rentals(start_date, end_date);

-- ============================================================
-- PAYMENTS
-- ============================================================
CREATE TABLE payments (
  id                 UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  payment_number     VARCHAR(30) NOT NULL UNIQUE,
  user_id            UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  order_id           UUID REFERENCES orders(id) ON DELETE SET NULL,
  rental_id          UUID REFERENCES rentals(id) ON DELETE SET NULL,
  amount             DECIMAL(10, 2) NOT NULL,
  commission         DECIMAL(10, 2) NOT NULL DEFAULT 0,
  method             VARCHAR(20) NOT NULL
                     CHECK (method IN ('evc', 'hormuud', 'cash', 'bank')),
  status             VARCHAR(20) NOT NULL DEFAULT 'pending'
                     CHECK (status IN ('pending', 'completed', 'failed', 'refunded')),
  external_reference VARCHAR(255),
  external_response  JSONB,
  failure_reason     TEXT,
  processed_at       TIMESTAMPTZ,
  created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT payment_target CHECK (
    (order_id IS NOT NULL AND rental_id IS NULL) OR
    (order_id IS NULL AND rental_id IS NOT NULL)
  )
);

CREATE INDEX idx_payments_user ON payments(user_id);
CREATE INDEX idx_payments_order ON payments(order_id);
CREATE INDEX idx_payments_rental ON payments(rental_id);
CREATE INDEX idx_payments_status ON payments(status);
CREATE INDEX idx_payments_created ON payments(created_at DESC);

-- ============================================================
-- REVIEWS
-- ============================================================
CREATE TABLE reviews (
  id             UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id        UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  shop_id        UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
  order_id       UUID REFERENCES orders(id) ON DELETE SET NULL,
  rental_id      UUID REFERENCES rentals(id) ON DELETE SET NULL,
  product_id     UUID REFERENCES products(id) ON DELETE CASCADE,
  rental_item_id UUID REFERENCES rental_items(id) ON DELETE CASCADE,
  rating         INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  title          VARCHAR(200),
  comment        TEXT,
  images         TEXT[] DEFAULT '{}',
  is_verified    BOOLEAN NOT NULL DEFAULT FALSE,
  helpful_count  INT NOT NULL DEFAULT 0,
  shop_reply     TEXT,
  shop_reply_at  TIMESTAMPTZ,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_reviews_shop ON reviews(shop_id);
CREATE INDEX idx_reviews_product ON reviews(product_id);
CREATE INDEX idx_reviews_rental_item ON reviews(rental_item_id);
CREATE INDEX idx_reviews_user ON reviews(user_id);

-- ============================================================
-- NOTIFICATIONS
-- ============================================================
CREATE TABLE notifications (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type       VARCHAR(30) NOT NULL
             CHECK (type IN ('order_update', 'payment', 'rental_reminder', 'rental_overdue', 'review', 'promotion', 'system')),
  title      VARCHAR(200) NOT NULL,
  body       TEXT NOT NULL,
  data       JSONB,
  is_read    BOOLEAN NOT NULL DEFAULT FALSE,
  read_at    TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_notifications_user ON notifications(user_id, is_read, created_at DESC);

-- ============================================================
-- DISPUTES (customer complaints)
-- ============================================================
CREATE TABLE disputes (
  id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  customer_id   UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  shop_id       UUID NOT NULL REFERENCES shops(id) ON DELETE RESTRICT,
  order_id      UUID REFERENCES orders(id) ON DELETE SET NULL,
  rental_id     UUID REFERENCES rentals(id) ON DELETE SET NULL,
  type          VARCHAR(30) NOT NULL
                CHECK (type IN ('damaged_product', 'wrong_item', 'not_delivered', 'late_delivery', 'refund_request', 'other')),
  subject       VARCHAR(200) NOT NULL,
  description   TEXT NOT NULL,
  evidence      TEXT[] DEFAULT '{}',
  status        VARCHAR(20) NOT NULL DEFAULT 'open'
                CHECK (status IN ('open', 'investigating', 'resolved', 'closed')),
  resolution    TEXT,
  resolved_by   UUID REFERENCES users(id) ON DELETE SET NULL,
  resolved_at   TIMESTAMPTZ,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_disputes_customer ON disputes(customer_id);
CREATE INDEX idx_disputes_shop ON disputes(shop_id);
CREATE INDEX idx_disputes_status ON disputes(status);

-- ============================================================
-- AUTO-UPDATE updated_at TRIGGERS
-- ============================================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER set_users_updated_at BEFORE UPDATE ON users
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_addresses_updated_at BEFORE UPDATE ON addresses
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_shops_updated_at BEFORE UPDATE ON shops
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_products_updated_at BEFORE UPDATE ON products
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_rental_items_updated_at BEFORE UPDATE ON rental_items
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_cart_items_updated_at BEFORE UPDATE ON cart_items
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_orders_updated_at BEFORE UPDATE ON orders
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_rentals_updated_at BEFORE UPDATE ON rentals
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_reviews_updated_at BEFORE UPDATE ON reviews
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_disputes_updated_at BEFORE UPDATE ON disputes
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

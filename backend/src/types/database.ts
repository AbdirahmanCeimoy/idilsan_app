// ============================================================
// DATABASE TYPES
// Matches the schema in src/db/migrations/001_initial_schema.sql
// ============================================================

export type UserRole = 'customer' | 'vendor' | 'admin';
export type ShopStatus = 'pending' | 'approved' | 'suspended' | 'rejected';
export type ShopPlan = 'free' | 'pro' | 'premium';
export type ProductCondition = 'new' | 'used' | 'refurbished';
export type RentalCondition = 'new' | 'excellent' | 'good' | 'fair';
export type CategoryType = 'material' | 'rental';

export type OrderStatus =
  | 'pending'
  | 'confirmed'
  | 'processing'
  | 'shipping'
  | 'delivered'
  | 'cancelled'
  | 'refunded';

export type PaymentStatus = 'pending' | 'paid' | 'failed' | 'refunded';
export type PaymentMethod = 'evc' | 'hormuud' | 'cash' | 'bank';

export type RentalStatus =
  | 'pending'
  | 'confirmed'
  | 'active'
  | 'returned'
  | 'completed'
  | 'cancelled'
  | 'overdue';

export type RentalPaymentStatus =
  | 'pending'
  | 'deposit_paid'
  | 'fully_paid'
  | 'refunded';

export type DisputeType =
  | 'damaged_product'
  | 'wrong_item'
  | 'not_delivered'
  | 'late_delivery'
  | 'refund_request'
  | 'other';

export type DisputeStatus = 'open' | 'investigating' | 'resolved' | 'closed';

export type NotificationType =
  | 'order_update'
  | 'payment'
  | 'rental_reminder'
  | 'rental_overdue'
  | 'review'
  | 'promotion'
  | 'system';

// ============================================================
// TABLE ROW TYPES
// ============================================================

export interface User {
  id: string;
  phone: string;
  email: string | null;
  password_hash: string;
  name: string;
  role: UserRole;
  avatar_url: string | null;
  is_verified: boolean;
  is_active: boolean;
  last_login_at: Date | null;
  created_at: Date;
  updated_at: Date;
}

export interface OtpCode {
  id: string;
  phone: string;
  code: string;
  purpose: 'register' | 'login' | 'password_reset';
  expires_at: Date;
  used_at: Date | null;
  attempts: number;
  created_at: Date;
}

export interface Address {
  id: string;
  user_id: string;
  label: string;
  city: string;
  district: string | null;
  street: string | null;
  landmark: string | null;
  latitude: number | null;
  longitude: number | null;
  is_default: boolean;
  created_at: Date;
  updated_at: Date;
}

export interface Category {
  id: string;
  name: string;
  slug: string;
  type: CategoryType;
  icon: string | null;
  description: string | null;
  parent_id: string | null;
  sort_order: number;
  is_active: boolean;
  created_at: Date;
}

export interface Shop {
  id: string;
  owner_id: string;
  name: string;
  slug: string;
  description: string | null;
  logo_url: string | null;
  cover_url: string | null;
  phone: string;
  whatsapp: string | null;
  email: string | null;
  city: string;
  district: string | null;
  street: string | null;
  latitude: number | null;
  longitude: number | null;
  business_license_url: string | null;
  status: ShopStatus;
  commission_rate: number;
  rental_commission_rate: number;
  plan: ShopPlan;
  rating: number;
  total_reviews: number;
  total_sales: number;
  operating_hours: Record<string, unknown> | null;
  rejection_reason: string | null;
  approved_at: Date | null;
  created_at: Date;
  updated_at: Date;
}

export interface Product {
  id: string;
  shop_id: string;
  category_id: string;
  name: string;
  slug: string;
  description: string | null;
  images: string[];
  price: number;
  original_price: number | null;
  unit: string;
  stock: number;
  min_order: number;
  condition: ProductCondition;
  specifications: Record<string, unknown> | null;
  tags: string[];
  is_active: boolean;
  views: number;
  total_sold: number;
  rating: number;
  total_reviews: number;
  created_at: Date;
  updated_at: Date;
}

export interface RentalItem {
  id: string;
  shop_id: string;
  category_id: string;
  name: string;
  slug: string;
  description: string | null;
  images: string[];
  hourly_rate: number | null;
  daily_rate: number;
  weekly_rate: number | null;
  monthly_rate: number | null;
  deposit: number;
  requires_operator: boolean;
  operator_fee_per_day: number | null;
  quantity: number;
  condition: RentalCondition;
  specifications: Record<string, unknown> | null;
  tags: string[];
  delivery_available: boolean;
  delivery_fee: number | null;
  rules: string[];
  late_fee_per_hour: number;
  grace_period_minutes: number;
  is_active: boolean;
  rating: number;
  total_rentals: number;
  created_at: Date;
  updated_at: Date;
}

export interface Order {
  id: string;
  order_number: string;
  customer_id: string;
  shop_id: string;
  subtotal: number;
  delivery_fee: number;
  discount: number;
  commission: number;
  total: number;
  status: OrderStatus;
  payment_status: PaymentStatus;
  payment_method: PaymentMethod | null;
  payment_reference: string | null;
  delivery_address_id: string | null;
  delivery_date: Date | null;
  notes: string | null;
  cancellation_reason: string | null;
  cancelled_at: Date | null;
  delivered_at: Date | null;
  created_at: Date;
  updated_at: Date;
}

export interface Rental {
  id: string;
  rental_number: string;
  customer_id: string;
  shop_id: string;
  item_id: string;
  item_name: string;
  quantity: number;
  start_date: Date;
  end_date: Date;
  duration_days: number;
  price_per_day: number;
  rental_fee: number;
  deposit: number;
  operator_fee: number;
  delivery_fee: number;
  commission: number;
  total: number;
  status: RentalStatus;
  payment_status: RentalPaymentStatus;
  payment_method: PaymentMethod | null;
  pickup_location: Record<string, unknown> | null;
  return_location: Record<string, unknown> | null;
  condition_pickup: Record<string, unknown> | null;
  condition_return: Record<string, unknown> | null;
  actual_return_date: Date | null;
  late_hours: number;
  late_fee: number;
  damage_fee: number;
  refund_amount: number;
  notes: string | null;
  cancellation_reason: string | null;
  created_at: Date;
  updated_at: Date;
}

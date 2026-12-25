-- =============================================================
-- DATABASE: online_pharmacy (v2.1 - Patched & Unified + TV3 Analytics/Marketing)
-- MySQL 8.0.16+ / InnoDB / utf8mb4
-- == [SỬA - TV3] Cập nhật tổng số bảng thực tế: 43 (39 bảng gốc + 4 bảng SEO) ==
-- Total tables: 43 (Single-pharmacy B2C/O2O, pickup at counter)
-- =============================================================

CREATE DATABASE IF NOT EXISTS online_pharmacy
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE online_pharmacy;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- Drop tables in exact reverse dependency order (safe for rerunning).
DROP TABLE IF EXISTS system_settings;
DROP TABLE IF EXISTS audit_logs;
DROP TABLE IF EXISTS activity_logs;
DROP TABLE IF EXISTS reminder_logs;
DROP TABLE IF EXISTS medication_reminders;
DROP TABLE IF EXISTS chat_messages;
DROP TABLE IF EXISTS chat_conversations;
DROP TABLE IF EXISTS product_reviews;
DROP TABLE IF EXISTS voucher_redemptions;
DROP TABLE IF EXISTS voucher_categories;
DROP TABLE IF EXISTS pickup_record_items;
DROP TABLE IF EXISTS pickup_records;
DROP TABLE IF EXISTS inventory_reservation_items;
DROP TABLE IF EXISTS inventory_reservations;
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS prescription_reviews;
DROP TABLE IF EXISTS prescription_items;
DROP TABLE IF EXISTS prescriptions;
DROP TABLE IF EXISTS order_status_histories;
DROP TABLE IF EXISTS order_item_batches;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS vouchers;
DROP TABLE IF EXISTS cart_items;
DROP TABLE IF EXISTS carts;
DROP TABLE IF EXISTS inventory_transactions;
DROP TABLE IF EXISTS purchase_receipt_items;
DROP TABLE IF EXISTS product_batches;
DROP TABLE IF EXISTS purchase_receipts;
DROP TABLE IF EXISTS suppliers;
DROP TABLE IF EXISTS product_images;
DROP TABLE IF EXISTS product_ingredients;
DROP TABLE IF EXISTS ingredients;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS manufacturers;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS pharmacist_profiles;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS roles;
DROP TABLE IF EXISTS article_ingredients;
DROP TABLE IF EXISTS article_products;
DROP TABLE IF EXISTS articles;
DROP TABLE IF EXISTS diseases;

SET FOREIGN_KEY_CHECKS = 1;

-- =============================================================
-- 1. ACCOUNTS & AUTHORIZATION
-- =============================================================

CREATE TABLE roles (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(80) NOT NULL,
  code VARCHAR(50) NOT NULL,
  description VARCHAR(255) NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_roles_code (code),
  UNIQUE KEY uq_roles_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE users (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  role_id BIGINT UNSIGNED NOT NULL,
  full_name VARCHAR(150) NOT NULL,
  email VARCHAR(191) NULL,
  phone VARCHAR(20) NULL,
  password VARCHAR(255) NOT NULL,
  date_of_birth DATE NULL,
  gender ENUM('male','female','other','unspecified') NOT NULL DEFAULT 'unspecified',
  avatar_url VARCHAR(500) NULL,
  address TEXT NULL,
  status ENUM('active','inactive','locked','pending') NOT NULL DEFAULT 'active',
  email_verified_at TIMESTAMP NULL,
  phone_verified_at TIMESTAMP NULL,
  last_login_at DATETIME NULL,
  remember_token VARCHAR(100) NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP NULL,
  UNIQUE KEY uq_users_email (email),
  UNIQUE KEY uq_users_phone (phone),
  KEY idx_users_role (role_id),
  CONSTRAINT fk_users_role FOREIGN KEY (role_id) REFERENCES roles(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_users_contact CHECK (email IS NOT NULL OR phone IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE pharmacist_profiles (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  license_number VARCHAR(100) NOT NULL,
  specialization VARCHAR(255) NULL,
  qualification VARCHAR(150) NULL,
  work_start_date DATE NULL,
  availability_status ENUM('online','busy','offline') NOT NULL DEFAULT 'offline',
  verification_status ENUM('pending','verified','rejected','suspended') NOT NULL DEFAULT 'pending',
  verified_by BIGINT UNSIGNED NULL,
  verified_at DATETIME NULL,
  bio TEXT NULL,
  note TEXT NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_pharmacist_user (user_id),
  UNIQUE KEY uq_pharmacist_license (license_number),
  KEY idx_pharmacist_verified_by (verified_by),
  KEY idx_pharmacist_availability (availability_status, verification_status),
  CONSTRAINT fk_pharmacist_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_pharmacist_verified_by FOREIGN KEY (verified_by) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================
-- 2. CATALOG & PRODUCTS
-- =============================================================

CREATE TABLE categories (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  parent_id BIGINT UNSIGNED NULL,
  code VARCHAR(30) NOT NULL,
  name VARCHAR(150) NOT NULL,
  slug VARCHAR(180) NOT NULL,
  description TEXT NULL,
  display_order INT UNSIGNED NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_categories_code (code),
  UNIQUE KEY uq_categories_slug (slug),
  KEY idx_categories_parent (parent_id),
  CONSTRAINT fk_categories_parent FOREIGN KEY (parent_id) REFERENCES categories(id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE manufacturers (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(190) NOT NULL,
  country VARCHAR(100) NULL,
  address VARCHAR(255) NULL,
  website VARCHAR(500) NULL,
  contact_email VARCHAR(191) NULL,
  phone VARCHAR(30) NULL,
  description TEXT NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_manufacturers_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE products (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  category_id BIGINT UNSIGNED NOT NULL,
  manufacturer_id BIGINT UNSIGNED NULL,
  sku VARCHAR(80) NOT NULL,
  barcode VARCHAR(100) NULL COMMENT 'Manufacturer EAN-13/UPC product-level barcode',
  name VARCHAR(255) NOT NULL,
  slug VARCHAR(280) NOT NULL,
  product_type ENUM('prescription','otc','supplement','healthcare','medical_device') NOT NULL,
  short_description VARCHAR(500) NULL,
  description LONGTEXT NULL,
  dosage_form VARCHAR(100) NULL,
  active_ingredient_summary TEXT NULL,
  strength VARCHAR(100) NULL,
  concentration VARCHAR(100) NULL,
  packaging VARCHAR(150) NULL,
  unit VARCHAR(50) NOT NULL DEFAULT 'Hộp',
  country_of_origin VARCHAR(100) NULL,
  registration_number VARCHAR(120) NULL,
  is_prescription BOOLEAN NOT NULL DEFAULT FALSE,
  is_chronic BOOLEAN NOT NULL DEFAULT FALSE,
  estimated_days_of_use SMALLINT UNSIGNED NULL,
  min_remaining_days_online SMALLINT UNSIGNED NULL,
  usage_instructions TEXT NULL,
  warnings TEXT NULL,
  contraindications TEXT NULL,
  advertising_certificate VARCHAR(150) NULL,
  price DECIMAL(15,2) NOT NULL DEFAULT 0.00,
  compare_at_price DECIMAL(15,2) NULL,
  seo_title VARCHAR(255) NULL,
  seo_description VARCHAR(500) NULL,
  status ENUM('draft','active','inactive','archived') NOT NULL DEFAULT 'draft',
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP NULL,
  UNIQUE KEY uq_products_sku (sku),
  UNIQUE KEY uq_products_slug (slug),
  UNIQUE KEY uq_products_barcode (barcode),
  KEY idx_products_category (category_id),
  KEY idx_products_manufacturer (manufacturer_id),
  KEY idx_products_type_status (product_type, status),
  KEY idx_products_prescription (is_prescription),
  KEY idx_products_name (name),
  CONSTRAINT fk_products_category FOREIGN KEY (category_id) REFERENCES categories(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_products_manufacturer FOREIGN KEY (manufacturer_id) REFERENCES manufacturers(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT chk_products_price CHECK (price >= 0),
  CONSTRAINT chk_products_compare_price CHECK (compare_at_price IS NULL OR compare_at_price >= 0),
  CONSTRAINT chk_products_days CHECK (estimated_days_of_use IS NULL OR estimated_days_of_use > 0),
  CONSTRAINT chk_products_min_remaining_days CHECK (min_remaining_days_online IS NULL OR min_remaining_days_online >= 0),
  CONSTRAINT chk_products_prescription_type CHECK (
    (product_type = 'prescription' AND is_prescription = TRUE) OR
    (product_type <> 'prescription' AND is_prescription = FALSE)
  )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE ingredients (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(190) NOT NULL,
  slug VARCHAR(220) NOT NULL,
  description TEXT NULL,
  seo_title VARCHAR(255) NULL,
  seo_description VARCHAR(500) NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_ingredients_name (name),
  UNIQUE KEY uq_ingredients_slug (slug)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE product_ingredients (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  product_id BIGINT UNSIGNED NOT NULL,
  ingredient_id BIGINT UNSIGNED NOT NULL,
  amount VARCHAR(100) NULL,
  note VARCHAR(255) NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_product_ingredient (product_id, ingredient_id),
  KEY idx_product_ingredients_ingredient (ingredient_id),
  CONSTRAINT fk_product_ingredients_product FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_product_ingredients_ingredient FOREIGN KEY (ingredient_id) REFERENCES ingredients(id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE product_images (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  product_id BIGINT UNSIGNED NOT NULL,
  image_url VARCHAR(500) NOT NULL,
  alt_text VARCHAR(255) NULL,
  is_primary BOOLEAN NOT NULL DEFAULT FALSE,
  sort_order INT UNSIGNED NOT NULL DEFAULT 0,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_product_images_product_sort (product_id, sort_order),
  CONSTRAINT fk_product_images_product FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================
-- 3. SUPPLIERS & PROCUREMENT
-- =============================================================

CREATE TABLE suppliers (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  code VARCHAR(50) NOT NULL,
  name VARCHAR(190) NOT NULL,
  tax_code VARCHAR(50) NULL,
  contact_person VARCHAR(150) NULL,
  phone VARCHAR(30) NULL,
  email VARCHAR(191) NULL,
  address TEXT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_suppliers_code (code),
  UNIQUE KEY uq_suppliers_tax_code (tax_code),
  KEY idx_suppliers_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE purchase_receipts (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  receipt_code VARCHAR(80) NOT NULL,
  supplier_id BIGINT UNSIGNED NOT NULL,
  receipt_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  status ENUM('draft','confirmed','cancelled') NOT NULL DEFAULT 'draft',
  subtotal DECIMAL(15,2) NOT NULL DEFAULT 0.00,
  discount_amount DECIMAL(15,2) NOT NULL DEFAULT 0.00,
  total_amount DECIMAL(15,2) NOT NULL DEFAULT 0.00,
  note TEXT NULL,
  created_by BIGINT UNSIGNED NOT NULL,
  confirmed_by BIGINT UNSIGNED NULL,
  confirmed_at DATETIME NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_purchase_receipt_code (receipt_code),
  KEY idx_purchase_receipts_supplier (supplier_id),
  KEY idx_purchase_receipts_created_by (created_by),
  KEY idx_purchase_receipts_confirmed_by (confirmed_by),
  CONSTRAINT fk_purchase_receipts_supplier FOREIGN KEY (supplier_id) REFERENCES suppliers(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_purchase_receipts_created_by FOREIGN KEY (created_by) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_purchase_receipts_confirmed_by FOREIGN KEY (confirmed_by) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT chk_purchase_receipts_amounts CHECK (subtotal >= 0 AND discount_amount >= 0 AND total_amount >= 0),
  CONSTRAINT chk_purchase_receipts_discount CHECK (discount_amount <= subtotal)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================
-- 4. INVENTORY & BATCHES
-- =============================================================

CREATE TABLE product_batches (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  product_id BIGINT UNSIGNED NOT NULL,
  purchase_receipt_id BIGINT UNSIGNED NULL,
  batch_number VARCHAR(100) NOT NULL,
  barcode VARCHAR(150) NULL COMMENT 'Internal batch-level barcode; manufacturer EAN-13 lives on products.barcode',
  qr_code VARCHAR(255) NULL COMMENT 'Internal batch-level QR token',
  quantity_received INT UNSIGNED NOT NULL DEFAULT 0,
  quantity_on_hand INT UNSIGNED NOT NULL DEFAULT 0,
  reserved_quantity INT UNSIGNED NOT NULL DEFAULT 0,
  manufacture_date DATE NULL,
  expiry_date DATE NOT NULL,
  unit_cost DECIMAL(15,2) NOT NULL DEFAULT 0.00,
  is_blocked BOOLEAN NOT NULL DEFAULT FALSE COMMENT 'Manual recall/damaged block; expiry state is computed dynamically from expiry_date',
  block_reason VARCHAR(255) NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_product_batch (product_id, batch_number),
  UNIQUE KEY uq_batch_barcode (barcode),
  UNIQUE KEY uq_batch_qr_code (qr_code),
  KEY idx_batches_product_expiry (product_id, expiry_date),
  KEY idx_batches_expiry_blocked (expiry_date, is_blocked),
  KEY idx_batches_receipt (purchase_receipt_id),
  CONSTRAINT fk_batches_product FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_batches_receipt FOREIGN KEY (purchase_receipt_id) REFERENCES purchase_receipts(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT chk_batch_reserved CHECK (reserved_quantity <= quantity_on_hand),
  CONSTRAINT chk_batch_dates CHECK (manufacture_date IS NULL OR expiry_date > manufacture_date),
  CONSTRAINT chk_batch_cost CHECK (unit_cost >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE purchase_receipt_items (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  receipt_id BIGINT UNSIGNED NOT NULL,
  product_id BIGINT UNSIGNED NOT NULL,
  batch_id BIGINT UNSIGNED NULL COMMENT 'Nullable while receipt is draft; required when confirmed',
  quantity INT UNSIGNED NOT NULL,
  unit_cost DECIMAL(15,2) NOT NULL,
  line_total DECIMAL(15,2) NOT NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_receipt_items_receipt (receipt_id),
  KEY idx_receipt_items_product (product_id),
  KEY idx_receipt_items_batch (batch_id),
  CONSTRAINT fk_receipt_items_receipt FOREIGN KEY (receipt_id) REFERENCES purchase_receipts(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_receipt_items_product FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_receipt_items_batch FOREIGN KEY (batch_id) REFERENCES product_batches(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT chk_receipt_item_quantity CHECK (quantity > 0),
  CONSTRAINT chk_receipt_item_amounts CHECK (unit_cost >= 0 AND line_total >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE inventory_transactions (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  product_id BIGINT UNSIGNED NOT NULL,
  batch_id BIGINT UNSIGNED NOT NULL,
  user_id BIGINT UNSIGNED NULL,
  transaction_type ENUM('purchase_in','sale_out','reserve','release','adjustment_in','adjustment_out','return_in','expired_out') NOT NULL,
  quantity INT UNSIGNED NOT NULL,
  reference_type VARCHAR(80) NULL,
  reference_id BIGINT UNSIGNED NULL,
  note VARCHAR(500) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_inventory_product_date (product_id, created_at),
  KEY idx_inventory_batch_date (batch_id, created_at),
  KEY idx_inventory_type_date (transaction_type, created_at),
  KEY idx_inventory_reference (reference_type, reference_id),
  KEY idx_inventory_user (user_id),
  CONSTRAINT fk_inventory_product FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_inventory_batch FOREIGN KEY (batch_id) REFERENCES product_batches(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_inventory_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT chk_inventory_quantity CHECK (quantity > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================
-- 5. CARTS, VOUCHERS & ORDERS
-- =============================================================

CREATE TABLE carts (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  status ENUM('active','converted','abandoned') NOT NULL DEFAULT 'active',
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_carts_user_status (user_id, status),
  CONSTRAINT fk_carts_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE cart_items (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  cart_id BIGINT UNSIGNED NOT NULL,
  product_id BIGINT UNSIGNED NOT NULL,
  quantity INT UNSIGNED NOT NULL DEFAULT 1,
  unit_price_snapshot DECIMAL(15,2) NOT NULL DEFAULT 0.00,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_cart_product (cart_id, product_id),
  KEY idx_cart_items_product (product_id),
  CONSTRAINT fk_cart_items_cart FOREIGN KEY (cart_id) REFERENCES carts(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_cart_items_product FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_cart_item_quantity CHECK (quantity > 0),
  CONSTRAINT chk_cart_item_price CHECK (unit_price_snapshot >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE vouchers (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  code VARCHAR(80) NOT NULL,
  name VARCHAR(150) NOT NULL,
  description TEXT NULL,
  discount_type ENUM('fixed_amount','percentage') NOT NULL,
  discount_value DECIMAL(15,2) NOT NULL,
  min_order_amount DECIMAL(15,2) NOT NULL DEFAULT 0.00,
  max_discount_amount DECIMAL(15,2) NULL,
  usage_limit INT UNSIGNED NULL,
  per_user_limit INT UNSIGNED NULL,
  starts_at DATETIME NOT NULL,
  ends_at DATETIME NOT NULL,
  -- == [THÊM - TV3] Phân biệt voucher Flash Sale khung giờ ngắn hiển thị trên Landing Page ==
  is_flash_sale BOOLEAN NOT NULL DEFAULT FALSE COMMENT 'TRUE if short-window Flash Sale promotion',
  -- == [/THÊM - TV3] ==
  status ENUM('draft','active','inactive','expired') NOT NULL DEFAULT 'active',
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_vouchers_code (code),
  KEY idx_vouchers_status_period (status, starts_at, ends_at),
  -- == [THÊM - TV3] Index tối ưu truy vấn Flash Sale đang diễn ra ==
  KEY idx_vouchers_flash_sale (is_flash_sale, status, starts_at, ends_at),
  -- == [/THÊM - TV3] ==
  CONSTRAINT chk_voucher_discount CHECK (
    (discount_type = 'percentage' AND discount_value > 0 AND discount_value <= 100) OR
    (discount_type = 'fixed_amount' AND discount_value > 0)
  ),
  CONSTRAINT chk_voucher_max_discount CHECK (max_discount_amount IS NULL OR max_discount_amount >= 0),
  CONSTRAINT chk_voucher_min_order CHECK (min_order_amount >= 0),
  CONSTRAINT chk_voucher_usage_limit CHECK (usage_limit IS NULL OR usage_limit > 0),
  CONSTRAINT chk_voucher_per_user_limit CHECK (per_user_limit IS NULL OR per_user_limit > 0),
  CONSTRAINT chk_voucher_period CHECK (ends_at > starts_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE orders (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_code VARCHAR(80) NOT NULL,
  user_id BIGINT UNSIGNED NULL COMMENT 'Nullable for walk-in counter customers',
  created_by BIGINT UNSIGNED NULL COMMENT 'Staff user who created a counter order',
  voucher_id BIGINT UNSIGNED NULL,
  order_channel ENUM('online','counter') NOT NULL DEFAULT 'online',
  -- == [THÊM - TV3] Snapshot UTM nguồn đơn hàng để tính doanh thu & số đơn theo kênh Marketing ==
  utm_source VARCHAR(100) NULL COMMENT 'Attributed marketing source snapshot at order placement',
  utm_medium VARCHAR(100) NULL COMMENT 'Attributed marketing medium snapshot at order placement',
  utm_campaign VARCHAR(150) NULL COMMENT 'Attributed marketing campaign snapshot at order placement',
  -- == [/THÊM - TV3] ==
  fulfillment_method ENUM('pickup_at_store','counter_direct') NOT NULL DEFAULT 'pickup_at_store',
  status ENUM('pending','awaiting_prescription','awaiting_pharmacist','approved','ready_for_pickup','completed','cancelled','expired','refunded') NOT NULL DEFAULT 'pending',
  payment_status ENUM('unpaid','pending','paid','partially_refunded','refunded','failed') NOT NULL DEFAULT 'unpaid',
  subtotal DECIMAL(15,2) NOT NULL DEFAULT 0.00,
  discount_amount DECIMAL(15,2) NOT NULL DEFAULT 0.00,
  total_amount DECIMAL(15,2) NOT NULL DEFAULT 0.00,
  paid_amount DECIMAL(15,2) NOT NULL DEFAULT 0.00,
  customer_note TEXT NULL,
  internal_note TEXT NULL,
  cancel_reason VARCHAR(500) NULL,
  placed_at DATETIME NULL,
  expires_at DATETIME NULL,
  completed_at DATETIME NULL,
  cancelled_at DATETIME NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_orders_code (order_code),
  KEY idx_orders_user_created (user_id, created_at),
  KEY idx_orders_status_created (status, created_at),
  KEY idx_orders_channel_created (order_channel, created_at),
  -- == [THÊM - TV3] Index tối ưu truy vấn doanh thu theo kênh UTM ==
  KEY idx_orders_utm_created (utm_source, created_at),
  -- == [/THÊM - TV3] ==
  KEY idx_orders_voucher (voucher_id),
  KEY idx_orders_created_by (created_by),
  CONSTRAINT fk_orders_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_orders_created_by FOREIGN KEY (created_by) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_orders_voucher FOREIGN KEY (voucher_id) REFERENCES vouchers(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT chk_orders_amounts CHECK (subtotal >= 0 AND discount_amount >= 0 AND total_amount >= 0 AND paid_amount >= 0),
  CONSTRAINT chk_orders_discount CHECK (discount_amount <= subtotal)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE order_items (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_id BIGINT UNSIGNED NOT NULL,
  product_id BIGINT UNSIGNED NOT NULL,
  product_name_snapshot VARCHAR(255) NOT NULL,
  sku_snapshot VARCHAR(80) NOT NULL,
  unit_snapshot VARCHAR(50) NOT NULL,
  quantity INT UNSIGNED NOT NULL,
  unit_price DECIMAL(15,2) NOT NULL,
  discount_amount DECIMAL(15,2) NOT NULL DEFAULT 0.00,
  line_total DECIMAL(15,2) NOT NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_order_items_order (order_id),
  KEY idx_order_items_product (product_id),
  CONSTRAINT fk_order_items_order FOREIGN KEY (order_id) REFERENCES orders(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_order_items_product FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_order_item_quantity CHECK (quantity > 0),
  CONSTRAINT chk_order_item_amounts CHECK (unit_price >= 0 AND discount_amount >= 0 AND line_total >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE order_item_batches (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_item_id BIGINT UNSIGNED NOT NULL,
  batch_id BIGINT UNSIGNED NOT NULL,
  quantity_allocated INT UNSIGNED NOT NULL,
  quantity_reserved INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Currently reserved qty for this batch allocation',
  quantity_picked INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Already dispensed/picked qty',
  unit_cost_snapshot DECIMAL(15,2) NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_order_item_batch (order_item_id, batch_id),
  KEY idx_order_item_batches_batch (batch_id),
  CONSTRAINT fk_order_item_batches_item FOREIGN KEY (order_item_id) REFERENCES order_items(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_order_item_batches_batch FOREIGN KEY (batch_id) REFERENCES product_batches(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_order_item_batch_allocated CHECK (quantity_allocated > 0),
  CONSTRAINT chk_order_item_batch_sum CHECK (quantity_reserved + quantity_picked <= quantity_allocated),
  CONSTRAINT chk_order_item_batch_cost CHECK (unit_cost_snapshot IS NULL OR unit_cost_snapshot >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE order_status_histories (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_id BIGINT UNSIGNED NOT NULL,
  old_status VARCHAR(50) NULL,
  new_status VARCHAR(50) NOT NULL,
  changed_by BIGINT UNSIGNED NULL,
  note VARCHAR(500) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_order_history_order_date (order_id, created_at),
  KEY idx_order_history_user (changed_by),
  CONSTRAINT fk_order_history_order FOREIGN KEY (order_id) REFERENCES orders(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_order_history_user FOREIGN KEY (changed_by) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================
-- 6. PRESCRIPTIONS & PHARMACIST REVIEW
-- =============================================================

CREATE TABLE prescriptions (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  order_id BIGINT UNSIGNED NULL,
  prescription_code VARCHAR(80) NOT NULL,
  file_path VARCHAR(500) NOT NULL COMMENT 'Private storage path only; never expose publicly',
  original_filename VARCHAR(255) NULL,
  mime_type VARCHAR(100) NOT NULL,
  file_size BIGINT UNSIGNED NULL,
  original_prescription_presented BOOLEAN NOT NULL DEFAULT FALSE,
  doctor_name VARCHAR(150) NULL,
  clinic_name VARCHAR(190) NULL,
  issued_date DATE NULL,
  status ENUM('submitted','under_review','approved','rejected','expired','used','cancelled') NOT NULL DEFAULT 'submitted',
  customer_note TEXT NULL,
  uploaded_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_prescriptions_code (prescription_code),
  UNIQUE KEY uq_prescriptions_order (order_id),
  KEY idx_prescriptions_user_status (user_id, status),
  KEY idx_prescriptions_status_uploaded (status, uploaded_at),
  CONSTRAINT fk_prescriptions_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_prescriptions_order FOREIGN KEY (order_id) REFERENCES orders(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE prescription_items (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  prescription_id BIGINT UNSIGNED NOT NULL,
  product_id BIGINT UNSIGNED NULL,
  medicine_name VARCHAR(255) NOT NULL,
  dosage VARCHAR(150) NULL,
  frequency VARCHAR(150) NULL,
  duration_days SMALLINT UNSIGNED NULL,
  quantity DECIMAL(12,3) NULL,
  instructions TEXT NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_prescription_items_prescription (prescription_id),
  KEY idx_prescription_items_product (product_id),
  CONSTRAINT fk_prescription_items_prescription FOREIGN KEY (prescription_id) REFERENCES prescriptions(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_prescription_items_product FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT chk_prescription_item_qty CHECK (quantity IS NULL OR quantity > 0),
  CONSTRAINT chk_prescription_item_days CHECK (duration_days IS NULL OR duration_days > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE prescription_reviews (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  prescription_id BIGINT UNSIGNED NOT NULL,
  pharmacist_id BIGINT UNSIGNED NOT NULL,
  decision ENUM('approved','rejected','request_more_info') NOT NULL,
  review_note TEXT NULL,
  hold_duration_hours SMALLINT UNSIGNED NULL,
  reviewed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_prescription_reviews_prescription (prescription_id, reviewed_at),
  KEY idx_prescription_reviews_pharmacist (pharmacist_id),
  CONSTRAINT fk_prescription_reviews_prescription FOREIGN KEY (prescription_id) REFERENCES prescriptions(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_prescription_reviews_pharmacist FOREIGN KEY (pharmacist_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_prescription_review_hold CHECK (hold_duration_hours IS NULL OR hold_duration_hours > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================
-- 7. PAYMENTS, RESERVATIONS & PICKUP AT STORE
-- =============================================================

CREATE TABLE payments (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_id BIGINT UNSIGNED NOT NULL,
  payment_code VARCHAR(100) NOT NULL,
  payment_method ENUM('cash_at_store','vnpay','momo','other') NOT NULL DEFAULT 'cash_at_store',
  provider_transaction_id VARCHAR(150) NULL,
  amount DECIMAL(15,2) NOT NULL,
  currency CHAR(3) NOT NULL DEFAULT 'VND',
  status ENUM('pending','successful','failed','cancelled','refunded') NOT NULL DEFAULT 'pending',
  request_payload LONGTEXT NULL COMMENT 'Sanitized request payload without secrets',
  response_payload LONGTEXT NULL COMMENT 'Sanitized callback payload',
  paid_at DATETIME NULL,
  verified_at DATETIME NULL,
  note VARCHAR(500) NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_payments_code (payment_code),
  UNIQUE KEY uq_payments_provider_txn (provider_transaction_id),
  KEY idx_payments_order_status (order_id, status),
  CONSTRAINT fk_payments_order FOREIGN KEY (order_id) REFERENCES orders(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_payments_amount CHECK (amount >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE inventory_reservations (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_id BIGINT UNSIGNED NOT NULL,
  prescription_review_id BIGINT UNSIGNED NULL,
  reserved_by BIGINT UNSIGNED NULL,
  status ENUM('active','partially_released','fulfilled','released','expired','cancelled') NOT NULL DEFAULT 'active',
  reserved_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at DATETIME NOT NULL,
  released_at DATETIME NULL,
  release_reason VARCHAR(255) NULL,
  note VARCHAR(500) NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_reservations_order_status (order_id, status),
  KEY idx_reservations_expiry (status, expires_at),
  KEY idx_reservations_review (prescription_review_id),
  KEY idx_reservations_user (reserved_by),
  CONSTRAINT fk_reservations_order FOREIGN KEY (order_id) REFERENCES orders(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_reservations_review FOREIGN KEY (prescription_review_id) REFERENCES prescription_reviews(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_reservations_user FOREIGN KEY (reserved_by) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT chk_reservation_period CHECK (expires_at > reserved_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE inventory_reservation_items (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  reservation_id BIGINT UNSIGNED NOT NULL,
  order_item_batch_id BIGINT UNSIGNED NOT NULL,
  batch_id BIGINT UNSIGNED NOT NULL,
  quantity_reserved INT UNSIGNED NOT NULL,
  quantity_released INT UNSIGNED NOT NULL DEFAULT 0,
  quantity_consumed INT UNSIGNED NOT NULL DEFAULT 0,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_reservation_batch (reservation_id, batch_id),
  KEY idx_reservation_items_order_batch (order_item_batch_id),
  KEY idx_reservation_items_batch (batch_id),
  CONSTRAINT fk_reservation_items_reservation FOREIGN KEY (reservation_id) REFERENCES inventory_reservations(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_reservation_items_order_batch FOREIGN KEY (order_item_batch_id) REFERENCES order_item_batches(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_reservation_items_batch FOREIGN KEY (batch_id) REFERENCES product_batches(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_reservation_item_qty CHECK (quantity_reserved > 0),
  CONSTRAINT chk_reservation_item_balance CHECK (quantity_released + quantity_consumed <= quantity_reserved)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE pickup_records (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_id BIGINT UNSIGNED NOT NULL,
  pickup_code VARCHAR(80) NOT NULL,
  processed_by BIGINT UNSIGNED NULL COMMENT 'Nullable while pending; required when verified/completed',
  pickup_status ENUM('pending','verified','completed','cancelled') NOT NULL DEFAULT 'pending',
  picked_up_at DATETIME NULL,
  customer_identity_note VARCHAR(255) NULL,
  note TEXT NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_pickup_code (pickup_code),
  KEY idx_pickup_order (order_id),
  KEY idx_pickup_processed_by (processed_by),
  CONSTRAINT fk_pickup_order FOREIGN KEY (order_id) REFERENCES orders(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pickup_processed_by FOREIGN KEY (processed_by) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE pickup_record_items (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  pickup_record_id BIGINT UNSIGNED NOT NULL,
  order_item_batch_id BIGINT UNSIGNED NOT NULL,
  batch_id BIGINT UNSIGNED NOT NULL,
  quantity_picked INT UNSIGNED NOT NULL,
  scanned_barcode VARCHAR(150) NULL,
  verified_at DATETIME NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_pickup_item_batch (pickup_record_id, order_item_batch_id),
  KEY idx_pickup_items_batch (batch_id),
  CONSTRAINT fk_pickup_items_record FOREIGN KEY (pickup_record_id) REFERENCES pickup_records(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_pickup_items_order_batch FOREIGN KEY (order_item_batch_id) REFERENCES order_item_batches(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pickup_items_batch FOREIGN KEY (batch_id) REFERENCES product_batches(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_pickup_item_quantity CHECK (quantity_picked > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================
-- 8. VOUCHERS & REVIEWS
-- =============================================================

CREATE TABLE voucher_categories (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  voucher_id BIGINT UNSIGNED NOT NULL,
  category_id BIGINT UNSIGNED NOT NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_voucher_category (voucher_id, category_id),
  KEY idx_voucher_categories_category (category_id),
  CONSTRAINT fk_voucher_categories_voucher FOREIGN KEY (voucher_id) REFERENCES vouchers(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_voucher_categories_category FOREIGN KEY (category_id) REFERENCES categories(id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE voucher_redemptions (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  voucher_id BIGINT UNSIGNED NOT NULL,
  user_id BIGINT UNSIGNED NULL,
  order_id BIGINT UNSIGNED NOT NULL,
  discount_amount DECIMAL(15,2) NOT NULL,
  status ENUM('applied','reversed') NOT NULL DEFAULT 'applied',
  redeemed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  reversed_at DATETIME NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_voucher_redemption_order (order_id),
  KEY idx_voucher_redemptions_voucher_user (voucher_id, user_id),
  CONSTRAINT fk_voucher_redemptions_voucher FOREIGN KEY (voucher_id) REFERENCES vouchers(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_voucher_redemptions_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_voucher_redemptions_order FOREIGN KEY (order_id) REFERENCES orders(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_voucher_redemption_discount CHECK (discount_amount >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE product_reviews (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  product_id BIGINT UNSIGNED NOT NULL,
  user_id BIGINT UNSIGNED NOT NULL,
  order_item_id BIGINT UNSIGNED NOT NULL,
  rating TINYINT UNSIGNED NOT NULL,
  title VARCHAR(190) NULL,
  content TEXT NULL,
  status ENUM('pending','published','hidden','rejected') NOT NULL DEFAULT 'pending',
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_product_reviews_user_item (user_id, order_item_id),
  KEY idx_product_reviews_product_status (product_id, status),
  KEY idx_product_reviews_order_item (order_item_id),
  CONSTRAINT fk_product_reviews_product FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_product_reviews_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_product_reviews_order_item FOREIGN KEY (order_item_id) REFERENCES order_items(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_product_review_rating CHECK (rating BETWEEN 1 AND 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================
-- 9. CONSULTATION & CHRONIC MEDICATION REMINDERS
-- =============================================================

CREATE TABLE chat_conversations (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  customer_id BIGINT UNSIGNED NOT NULL,
  pharmacist_id BIGINT UNSIGNED NULL,
  conversation_type ENUM('chat','question') NOT NULL DEFAULT 'chat',
  status ENUM('open','waiting','closed') NOT NULL DEFAULT 'open',
  subject VARCHAR(190) NULL,
  started_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  first_response_at DATETIME NULL COMMENT 'Cached first pharmacist reply time for Dashboard SLA KPI',
  last_message_at DATETIME NULL,
  closed_at DATETIME NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_chat_customer_status (customer_id, status),
  KEY idx_chat_pharmacist_status (pharmacist_id, status),
  KEY idx_chat_status_last_msg (status, last_message_at),
  CONSTRAINT fk_chat_customer FOREIGN KEY (customer_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_chat_pharmacist FOREIGN KEY (pharmacist_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT chk_chat_period CHECK (closed_at IS NULL OR closed_at >= started_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE chat_messages (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  conversation_id BIGINT UNSIGNED NOT NULL,
  sender_id BIGINT UNSIGNED NULL COMMENT 'Nullable for automated system messages',
  message_type ENUM('text','image','file','system') NOT NULL DEFAULT 'text',
  message_text TEXT NULL,
  attachment_url VARCHAR(500) NULL,
  read_at DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_chat_messages_conversation_date (conversation_id, created_at),
  KEY idx_chat_messages_sender (sender_id),
  CONSTRAINT fk_chat_messages_conversation FOREIGN KEY (conversation_id) REFERENCES chat_conversations(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_chat_messages_sender FOREIGN KEY (sender_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE medication_reminders (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  product_id BIGINT UNSIGNED NULL,
  source_order_item_id BIGINT UNSIGNED NULL,
  reminder_type ENUM('manual','suggested') NOT NULL DEFAULT 'manual',
  medication_name VARCHAR(255) NOT NULL,
  dosage_instruction VARCHAR(255) NULL,
  estimated_usage_days SMALLINT UNSIGNED NULL,
  frequency_per_day TINYINT UNSIGNED NULL,
  frequency_days SMALLINT UNSIGNED NULL,
  reminder_time TIME NULL COMMENT 'Nullable when user only configures periodic reorder reminders',
  start_date DATE NOT NULL,
  end_date DATE NULL,
  next_reorder_date DATE NULL,
  next_reminder_at DATETIME NULL,
  status ENUM('active','paused','completed','cancelled') NOT NULL DEFAULT 'active',
  note TEXT NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_reminders_user_status (user_id, status),
  KEY idx_reminders_next_reorder (next_reorder_date, status),
  KEY idx_reminders_status_next_at (status, next_reminder_at),
  KEY idx_reminders_product (product_id),
  KEY idx_reminders_source_order_item (source_order_item_id),
  CONSTRAINT fk_reminders_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_reminders_product FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_reminders_order_item FOREIGN KEY (source_order_item_id) REFERENCES order_items(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT chk_reminders_period CHECK (end_date IS NULL OR end_date >= start_date),
  CONSTRAINT chk_reminders_usage_days CHECK (estimated_usage_days IS NULL OR estimated_usage_days > 0),
  CONSTRAINT chk_reminders_freq_per_day CHECK (frequency_per_day IS NULL OR frequency_per_day > 0),
  CONSTRAINT chk_reminders_freq_days CHECK (frequency_days IS NULL OR frequency_days > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE reminder_logs (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  reminder_id BIGINT UNSIGNED NOT NULL,
  scheduled_at DATETIME NOT NULL,
  sent_at DATETIME NULL,
  channel ENUM('in_app','email','sms_demo') NOT NULL DEFAULT 'in_app',
  status ENUM('pending','sent','failed','skipped') NOT NULL DEFAULT 'pending',
  message VARCHAR(500) NULL,
  error_message VARCHAR(500) NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_reminder_logs_schedule (reminder_id, scheduled_at),
  KEY idx_reminder_logs_status_schedule (status, scheduled_at),
  CONSTRAINT fk_reminder_logs_reminder FOREIGN KEY (reminder_id) REFERENCES medication_reminders(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================
-- 10. ACTIVITY / AUDIT / SETTINGS
-- =============================================================

CREATE TABLE activity_logs (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  -- == [SỬA - TV3] Chốt quy ước event_type chuẩn cho Tracking & Phễu chuyển đổi ==
  event_type VARCHAR(100) NOT NULL COMMENT 'Standard values: page_view, product_view, search, add_to_cart, begin_checkout, purchase',
  -- == [/SỬA - TV3] ==
  user_id BIGINT UNSIGNED NULL,
  session_id VARCHAR(150) NULL,
  target_type VARCHAR(100) NULL,
  target_id BIGINT UNSIGNED NULL,
  -- == [THÊM - TV3] Tách cột lọc thường xuyên cho Dashboard Traffic & Phễu chuyển đổi ==
  utm_source VARCHAR(100) NULL,
  utm_campaign VARCHAR(150) NULL,
  device_type ENUM('desktop','mobile','tablet','other') NULL,
  page_url VARCHAR(500) NULL,
  -- == [/THÊM - TV3] ==
  -- == [SỬA - TV3] Đổi metadata từ LONGTEXT sang JSON (chỉ lưu dữ liệu phụ đặc thù từng event) ==
  metadata JSON NULL,
  -- == [/SỬA - TV3] ==
  ip_hash VARCHAR(128) NULL,
  user_agent VARCHAR(500) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_activity_event_date (event_type, created_at),
  KEY idx_activity_user_date (user_id, created_at),
  KEY idx_activity_target (target_type, target_id),
  KEY idx_activity_session (session_id, created_at),
  -- == [THÊM - TV3] Index tối ưu lọc Traffic & Phễu chuyển đổi theo kênh UTM ==
  KEY idx_activity_utm_date (utm_source, created_at),
  -- == [/THÊM - TV3] ==
  CONSTRAINT fk_activity_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE audit_logs (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NULL,
  -- == [SỬA - TV3] Chốt quy ước action bảo mật phục vụ Dashboard An toàn vận hành ==
  action VARCHAR(100) NOT NULL COMMENT 'Security standard values: login_failed, login_success, account_locked, suspicious_payment',
  -- == [/SỬA - TV3] ==
  entity_type VARCHAR(100) NOT NULL,
  entity_id BIGINT UNSIGNED NULL,
  old_values LONGTEXT NULL,
  new_values LONGTEXT NULL,
  ip_address VARCHAR(45) NULL,
  user_agent VARCHAR(500) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_audit_entity (entity_type, entity_id),
  KEY idx_audit_action_date (action, created_at),
  KEY idx_audit_user_date (user_id, created_at),
  CONSTRAINT fk_audit_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE system_settings (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  setting_key VARCHAR(150) NOT NULL,
  setting_value LONGTEXT NOT NULL,
  description VARCHAR(500) NULL,
  updated_by BIGINT UNSIGNED NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_system_settings_key (setting_key),
  KEY idx_system_settings_updated_by (updated_by),
  CONSTRAINT fk_system_settings_user FOREIGN KEY (updated_by) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE diseases (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  parent_id BIGINT UNSIGNED NULL COMMENT 'Self-referencing group, e.g. Bệnh tim mạch -> Tăng huyết áp',
  icd10_code VARCHAR(20) NULL COMMENT 'Reference ICD-10 code when verified',
  name VARCHAR(190) NOT NULL,
  slug VARCHAR(220) NOT NULL,
  summary VARCHAR(500) NULL,
  overview LONGTEXT NULL,
  symptoms TEXT NULL,
  causes TEXT NULL,
  prevention TEXT NULL,
  is_chronic BOOLEAN NOT NULL DEFAULT FALSE COMMENT 'Marks chronic conditions tied to refill campaigns',
  thumbnail_url VARCHAR(500) NULL,
  seo_title VARCHAR(255) NULL,
  seo_description VARCHAR(500) NULL,
  display_order INT UNSIGNED NOT NULL DEFAULT 0,
  status ENUM('draft','active','inactive') NOT NULL DEFAULT 'active',
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP NULL,
  UNIQUE KEY uq_diseases_name (name),
  UNIQUE KEY uq_diseases_slug (slug),
  KEY idx_diseases_parent (parent_id),
  KEY idx_diseases_icd10 (icd10_code),
  KEY idx_diseases_chronic_status (is_chronic, status),
  CONSTRAINT fk_diseases_parent FOREIGN KEY (parent_id) REFERENCES diseases(id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE articles (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  disease_id BIGINT UNSIGNED NULL COMMENT 'Primary disease topic; NULL for general or ingredient-only articles',
  author_id BIGINT UNSIGNED NOT NULL,
  reviewed_by BIGINT UNSIGNED NULL COMMENT 'Verified pharmacist reviewing medical accuracy (E-E-A-T)',
  article_type ENUM('disease_guide','ingredient_guide','symptom_guide','medication_usage','health_tip') NOT NULL DEFAULT 'disease_guide',
  title VARCHAR(255) NOT NULL,
  slug VARCHAR(280) NOT NULL,
  excerpt VARCHAR(500) NULL,
  content LONGTEXT NOT NULL,
  thumbnail_url VARCHAR(500) NULL,
  thumbnail_alt VARCHAR(255) NULL,
  medical_disclaimer TEXT NULL COMMENT 'Informational disclaimer; does not replace physician diagnosis',
  seo_title VARCHAR(255) NULL,
  seo_description VARCHAR(500) NULL,
  canonical_url VARCHAR(500) NULL,
  focus_keyword VARCHAR(150) NULL,
  schema_type ENUM('MedicalWebPage','Article','FAQPage','Drug') NOT NULL DEFAULT 'MedicalWebPage',
  reading_time_minutes TINYINT UNSIGNED NULL,
  view_count INT UNSIGNED NOT NULL DEFAULT 0,
  status ENUM('draft','pending_review','approved','published','archived') NOT NULL DEFAULT 'draft',
  submitted_at DATETIME NULL,
  reviewed_at DATETIME NULL,
  review_note TEXT NULL,
  published_at DATETIME NULL,
  next_review_date DATE NULL COMMENT 'Periodic content freshness review reminder',
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP NULL,
  UNIQUE KEY uq_articles_slug (slug),
  KEY idx_articles_disease_status (disease_id, status),
  KEY idx_articles_type_status_pub (article_type, status, published_at),
  KEY idx_articles_author (author_id),
  KEY idx_articles_reviewed_by (reviewed_by),
  KEY idx_articles_next_review (next_review_date, status),
  CONSTRAINT fk_articles_disease FOREIGN KEY (disease_id) REFERENCES diseases(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_articles_author FOREIGN KEY (author_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_articles_reviewed_by FOREIGN KEY (reviewed_by) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT chk_articles_reading_time CHECK (reading_time_minutes IS NULL OR reading_time_minutes > 0),
  CONSTRAINT chk_articles_published CHECK (status <> 'published' OR published_at IS NOT NULL),
  CONSTRAINT chk_articles_review_dates CHECK (submitted_at IS NULL OR reviewed_at IS NULL OR reviewed_at >= submitted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE article_products (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  article_id BIGINT UNSIGNED NOT NULL,
  product_id BIGINT UNSIGNED NOT NULL,
  relation_type ENUM('recommended','related_device','mentioned') NOT NULL DEFAULT 'recommended',
  display_order INT UNSIGNED NOT NULL DEFAULT 0,
  note VARCHAR(255) NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_article_product (article_id, product_id),
  KEY idx_article_products_product (product_id),
  CONSTRAINT fk_article_products_article FOREIGN KEY (article_id) REFERENCES articles(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_article_products_product FOREIGN KEY (product_id) REFERENCES products(id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE article_ingredients (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  article_id BIGINT UNSIGNED NOT NULL,
  ingredient_id BIGINT UNSIGNED NOT NULL,
  is_primary BOOLEAN NOT NULL DEFAULT FALSE,
  note VARCHAR(255) NULL,
  created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_article_ingredient (article_id, ingredient_id),
  KEY idx_article_ingredients_ingredient (ingredient_id),
  CONSTRAINT fk_article_ingredients_article FOREIGN KEY (article_id) REFERENCES articles(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_article_ingredients_ingredient FOREIGN KEY (ingredient_id) REFERENCES ingredients(id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================
-- BUSINESS RULES TO ENFORCE IN LARAVEL TRANSACTIONS / SERVICES
-- =============================================================
-- 1) Expiry status is computed dynamically from expiry_date & system_settings.expiry_warning_days:
--    <= 0 days remaining: expired (blocked from sale); 1..threshold: near_expiry; > threshold: sellable.
--    Use product_batches.is_blocked strictly for manual recall/damaged stock locks.
-- 2) FEFO: lock selected product_batches rows with SELECT ... FOR UPDATE; exclude expired/blocked
--    batches and batches with remaining days < COALESCE(products.min_remaining_days_online, default).
-- 3) Voucher: never apply to prescription products (is_prescription = 1 / product_type = 'prescription');
--    if an order using a voucher is cancelled/refunded, flip voucher_redemptions.status to 'reversed'.
-- 4) Reviews: only allow user who owns a completed order_item; block efficacy reviews on prescription drugs.
-- 5) Cross-table consistency: ensure inventory_reservation_items.batch_id and pickup_record_items.batch_id
--    match order_item_batches.batch_id inside DB::transaction().
-- 6) Payment callback: verify signature/amount/order_code and rely on UNIQUE(provider_transaction_id)
--    for idempotency.
-- 7) Pickup & Counter: set pickup_records.processed_by when moving status to 'verified'/'completed';
--    allow orders.user_id = NULL only when recording walk-in counter purchases.
-- 8) Dashboard KPIs: revenue comes from completed orders/order_items (minus refunds), never activity_logs;
--    pharmacist SLA uses chat_conversations.first_response_at - started_at and prescription review latency.
-- == [THÊM - TV3] Quy ước chuẩn cho Tracking, Attribution, Flash Sale & Security Dashboard ==
-- 9) Tracking & Security standards:
--    - activity_logs.event_type: 'page_view', 'product_view', 'search', 'add_to_cart', 'begin_checkout', 'purchase'.
--    - audit_logs.action (security): 'login_failed', 'login_success', 'account_locked', 'suspicious_payment'.
--    - orders.utm_source / utm_medium / utm_campaign: snapshot marketing attribution at checkout time.
--    - vouchers.is_flash_sale = TRUE marks short-window Flash Sale vouchers for Landing Page display.
-- == [/THÊM - TV3] ==
-- =============================================================

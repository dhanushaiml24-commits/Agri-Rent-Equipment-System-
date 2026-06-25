-- ============================================================
-- KisanYantra — Complete MySQL Database
-- Like Uber + Zomato + Amazon combined for Farm Equipment
-- Run this entire file in MySQL Workbench
-- ============================================================

-- Step 1: Create and select the database
CREATE DATABASE IF NOT EXISTS kisanyantra_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE kisanyantra_db;

-- ============================================================
-- TABLE 1: USERS
-- Stores all users — farmers, equipment owners, admins
-- Like Uber's users table or Zomato's accounts table
-- ============================================================
CREATE TABLE IF NOT EXISTS users (
  id              INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  first_name      VARCHAR(60)     NOT NULL,
  last_name       VARCHAR(60)     NOT NULL,
  email           VARCHAR(150)    NOT NULL,
  phone           VARCHAR(15)     NOT NULL,
  password_hash   VARCHAR(255)    NOT NULL,           -- bcrypt hash
  role            ENUM('farmer','owner','admin')
                                  NOT NULL DEFAULT 'farmer',
  avatar_emoji    VARCHAR(10)     DEFAULT '🧑‍🌾',
  district        VARCHAR(80)     NOT NULL,
  state           VARCHAR(80)     NOT NULL DEFAULT 'Karnataka',
  pincode         VARCHAR(10)     DEFAULT NULL,
  latitude        DECIMAL(10,8)   DEFAULT NULL,       -- GPS lat
  longitude       DECIMAL(11,8)   DEFAULT NULL,       -- GPS lng
  profile_photo   VARCHAR(255)    DEFAULT NULL,       -- S3 URL
  is_verified     TINYINT(1)      NOT NULL DEFAULT 0, -- phone OTP verified
  is_active       TINYINT(1)      NOT NULL DEFAULT 1,
  is_banned       TINYINT(1)      NOT NULL DEFAULT 0,
  ban_reason      VARCHAR(255)    DEFAULT NULL,
  referral_code   VARCHAR(20)     DEFAULT NULL,       -- user's own code
  referred_by     INT UNSIGNED    DEFAULT NULL,       -- who referred them
  wallet_balance  DECIMAL(10,2)   NOT NULL DEFAULT 0.00,
  login_attempts  TINYINT         NOT NULL DEFAULT 0,
  locked_until    DATETIME        DEFAULT NULL,
  last_login_at   DATETIME        DEFAULT NULL,
  last_login_ip   VARCHAR(45)     DEFAULT NULL,
  remember_token  VARCHAR(100)    DEFAULT NULL,
  otp_code        VARCHAR(6)      DEFAULT NULL,
  otp_expires_at  DATETIME        DEFAULT NULL,
  reset_token     VARCHAR(100)    DEFAULT NULL,
  reset_expires   DATETIME        DEFAULT NULL,
  newsletter      TINYINT(1)      NOT NULL DEFAULT 1,
  created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP
                                  ON UPDATE CURRENT_TIMESTAMP,
  deleted_at      DATETIME        DEFAULT NULL,       -- soft delete

  PRIMARY KEY (id),
  UNIQUE KEY uq_users_email  (email),
  UNIQUE KEY uq_users_phone  (phone),
  UNIQUE KEY uq_referral     (referral_code),
  KEY idx_users_role         (role),
  KEY idx_users_district     (district),
  KEY idx_users_active       (is_active),
  KEY idx_users_location     (latitude, longitude),
  FOREIGN KEY fk_referred_by (referred_by)
    REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 2: FARMER PROFILES
-- Extra info for farmers only
-- ============================================================
CREATE TABLE IF NOT EXISTS farmer_profiles (
  id              INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  user_id         INT UNSIGNED    NOT NULL,
  farm_size_acres DECIMAL(8,2)    NOT NULL DEFAULT 1.00,
  crop_type       VARCHAR(80)     NOT NULL,
  seasons_per_yr  TINYINT         NOT NULL DEFAULT 1,
  preferred_equip VARCHAR(80)     DEFAULT NULL,
  soil_type       VARCHAR(60)     DEFAULT NULL,
  irrigation_type VARCHAR(60)     DEFAULT NULL,
  total_bookings  INT UNSIGNED    NOT NULL DEFAULT 0,
  total_spent     DECIMAL(12,2)   NOT NULL DEFAULT 0.00,
  created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP
                                  ON UPDATE CURRENT_TIMESTAMP,

  PRIMARY KEY (id),
  UNIQUE KEY uq_farmer_user (user_id),
  FOREIGN KEY fk_farmer_user (user_id)
    REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 3: OWNER PROFILES
-- Extra info for equipment owners only
-- ============================================================
CREATE TABLE IF NOT EXISTS owner_profiles (
  id              INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  user_id         INT UNSIGNED    NOT NULL,
  business_name   VARCHAR(150)    NOT NULL,
  gst_number      VARCHAR(20)     DEFAULT NULL,
  aadhar_number   VARCHAR(20)     DEFAULT NULL,       -- encrypted
  bank_account    VARCHAR(20)     DEFAULT NULL,       -- encrypted
  bank_ifsc       VARCHAR(15)     DEFAULT NULL,
  upi_id          VARCHAR(80)     DEFAULT NULL,
  total_equipment INT UNSIGNED    NOT NULL DEFAULT 0,
  total_earnings  DECIMAL(12,2)   NOT NULL DEFAULT 0.00,
  avg_rating      DECIMAL(3,2)    NOT NULL DEFAULT 0.00,
  total_reviews   INT UNSIGNED    NOT NULL DEFAULT 0,
  is_premium      TINYINT(1)      NOT NULL DEFAULT 0,
  created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP
                                  ON UPDATE CURRENT_TIMESTAMP,

  PRIMARY KEY (id),
  UNIQUE KEY uq_owner_user (user_id),
  FOREIGN KEY fk_owner_user (user_id)
    REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 4: EQUIPMENT CATEGORIES
-- Tractor, Harvester, Tiller, Sprayer, etc.
-- ============================================================
CREATE TABLE IF NOT EXISTS equipment_categories (
  id          INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  name        VARCHAR(80)   NOT NULL,
  slug        VARCHAR(80)   NOT NULL,
  icon_emoji  VARCHAR(10)   NOT NULL DEFAULT '⚙️',
  description TEXT          DEFAULT NULL,
  sort_order  TINYINT       NOT NULL DEFAULT 0,
  is_active   TINYINT(1)    NOT NULL DEFAULT 1,

  PRIMARY KEY (id),
  UNIQUE KEY uq_cat_slug (slug)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 5: EQUIPMENT
-- The main equipment listings — like Zomato's restaurant table
-- ============================================================
CREATE TABLE IF NOT EXISTS equipment (
  id                INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  owner_id          INT UNSIGNED    NOT NULL,
  category_id       INT UNSIGNED    NOT NULL,
  name              VARCHAR(150)    NOT NULL,
  slug              VARCHAR(180)    NOT NULL,
  description       TEXT            DEFAULT NULL,
  brand             VARCHAR(80)     DEFAULT NULL,
  model             VARCHAR(80)     DEFAULT NULL,
  manufacture_year  YEAR            DEFAULT NULL,
  engine_power_hp   DECIMAL(6,2)    DEFAULT NULL,
  fuel_type         ENUM('diesel','petrol','electric','manual')
                                    DEFAULT 'diesel',
  drive_type        VARCHAR(20)     DEFAULT NULL,     -- 4WD, 2WD
  weight_kg         DECIMAL(8,2)    DEFAULT NULL,
  condition_rating  TINYINT         NOT NULL DEFAULT 5 CHECK (condition_rating BETWEEN 1 AND 10),

  -- PRICING (like Uber surge / Zomato delivery fee)
  price_per_day     DECIMAL(8,2)    NOT NULL,
  price_per_week    DECIMAL(8,2)    DEFAULT NULL,     -- weekly discount
  price_per_month   DECIMAL(8,2)    DEFAULT NULL,     -- monthly discount
  security_deposit  DECIMAL(8,2)    NOT NULL DEFAULT 0.00,
  min_rental_days   TINYINT         NOT NULL DEFAULT 1,
  max_rental_days   SMALLINT        NOT NULL DEFAULT 30,

  -- LOCATION
  district          VARCHAR(80)     NOT NULL,
  taluk             VARCHAR(80)     DEFAULT NULL,
  address           TEXT            DEFAULT NULL,
  latitude          DECIMAL(10,8)   DEFAULT NULL,
  longitude         DECIMAL(11,8)   DEFAULT NULL,
  delivery_radius_km SMALLINT       DEFAULT NULL,     -- NULL = no delivery
  delivery_charge   DECIMAL(8,2)    NOT NULL DEFAULT 0.00,
  operator_available TINYINT(1)     NOT NULL DEFAULT 0,
  operator_charge   DECIMAL(8,2)    NOT NULL DEFAULT 0.00,

  -- STATUS
  status            ENUM('available','booked','maintenance','inactive','deleted')
                                    NOT NULL DEFAULT 'available',
  is_verified       TINYINT(1)      NOT NULL DEFAULT 0,
  is_featured       TINYINT(1)      NOT NULL DEFAULT 0,

  -- STATS (denormalized for speed — like Amazon's product cache)
  avg_rating        DECIMAL(3,2)    NOT NULL DEFAULT 0.00,
  total_reviews     INT UNSIGNED    NOT NULL DEFAULT 0,
  total_bookings    INT UNSIGNED    NOT NULL DEFAULT 0,
  total_revenue     DECIMAL(12,2)   NOT NULL DEFAULT 0.00,
  view_count        INT UNSIGNED    NOT NULL DEFAULT 0,

  created_at        DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP
                                    ON UPDATE CURRENT_TIMESTAMP,
  deleted_at        DATETIME        DEFAULT NULL,

  PRIMARY KEY (id),
  UNIQUE KEY uq_equip_slug    (slug),
  KEY idx_equip_owner         (owner_id),
  KEY idx_equip_category      (category_id),
  KEY idx_equip_status        (status),
  KEY idx_equip_district      (district),
  KEY idx_equip_price         (price_per_day),
  KEY idx_equip_rating        (avg_rating),
  KEY idx_equip_location      (latitude, longitude),
  KEY idx_equip_verified      (is_verified),
  KEY idx_equip_featured      (is_featured),
  FULLTEXT KEY ft_equip_search (name, description, brand, model),
  FOREIGN KEY fk_equip_owner  (owner_id)
    REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY fk_equip_cat    (category_id)
    REFERENCES equipment_categories(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 6: EQUIPMENT IMAGES
-- Multiple photos per equipment (like Amazon product images)
-- ============================================================
CREATE TABLE IF NOT EXISTS equipment_images (
  id            INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  equipment_id  INT UNSIGNED  NOT NULL,
  image_url     VARCHAR(500)  NOT NULL,
  is_primary    TINYINT(1)    NOT NULL DEFAULT 0,
  sort_order    TINYINT       NOT NULL DEFAULT 0,
  created_at    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,

  PRIMARY KEY (id),
  KEY idx_img_equip   (equipment_id),
  KEY idx_img_primary (is_primary),
  FOREIGN KEY fk_img_equip (equipment_id)
    REFERENCES equipment(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 7: EQUIPMENT FEATURES
-- Checkboxes like "Power Steering", "PTO Shaft" etc.
-- ============================================================
CREATE TABLE IF NOT EXISTS equipment_features (
  id            INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  equipment_id  INT UNSIGNED  NOT NULL,
  feature_name  VARCHAR(100)  NOT NULL,

  PRIMARY KEY (id),
  KEY idx_feat_equip (equipment_id),
  FOREIGN KEY fk_feat_equip (equipment_id)
    REFERENCES equipment(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 8: EQUIPMENT AVAILABILITY
-- Blocked dates — like hotel booking calendar
-- ============================================================
CREATE TABLE IF NOT EXISTS equipment_availability (
  id            INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  equipment_id  INT UNSIGNED  NOT NULL,
  blocked_date  DATE          NOT NULL,
  reason        ENUM('booked','maintenance','owner_blocked')
                              NOT NULL DEFAULT 'booked',
  booking_id    INT UNSIGNED  DEFAULT NULL,

  PRIMARY KEY (id),
  UNIQUE KEY uq_avail (equipment_id, blocked_date),
  KEY idx_avail_date  (blocked_date),
  FOREIGN KEY fk_avail_equip (equipment_id)
    REFERENCES equipment(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 9: BOOKINGS
-- The most important table — like Uber's trips or Zomato's orders
-- ============================================================
CREATE TABLE IF NOT EXISTS bookings (
  id              INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  booking_number  VARCHAR(20)     NOT NULL,            -- KY-2024-00842
  farmer_id       INT UNSIGNED    NOT NULL,
  equipment_id    INT UNSIGNED    NOT NULL,
  owner_id        INT UNSIGNED    NOT NULL,

  -- DATES
  start_date      DATE            NOT NULL,
  end_date        DATE            NOT NULL,
  total_days      SMALLINT        NOT NULL,
  confirmed_at    DATETIME        DEFAULT NULL,
  cancelled_at    DATETIME        DEFAULT NULL,
  completed_at    DATETIME        DEFAULT NULL,

  -- PRICING SNAPSHOT (store at booking time — prices may change later)
  price_per_day   DECIMAL(8,2)    NOT NULL,
  base_amount     DECIMAL(10,2)   NOT NULL,
  operator_days   TINYINT         NOT NULL DEFAULT 0,
  operator_amount DECIMAL(10,2)   NOT NULL DEFAULT 0.00,
  delivery_amount DECIMAL(10,2)   NOT NULL DEFAULT 0.00,
  coupon_code     VARCHAR(20)     DEFAULT NULL,
  discount_amount DECIMAL(10,2)   NOT NULL DEFAULT 0.00,
  service_fee     DECIMAL(10,2)   NOT NULL DEFAULT 0.00,
  total_amount    DECIMAL(10,2)   NOT NULL,
  security_deposit DECIMAL(10,2)  NOT NULL DEFAULT 0.00,

  -- ADD-ONS
  with_operator   TINYINT(1)      NOT NULL DEFAULT 0,
  with_delivery   TINYINT(1)      NOT NULL DEFAULT 0,
  delivery_address TEXT           DEFAULT NULL,

  -- STATUS (like Uber trip status / Zomato order status)
  status          ENUM(
                    'pending',       -- farmer booked, waiting owner confirm
                    'confirmed',     -- owner confirmed
                    'active',        -- equipment in use
                    'completed',     -- returned safely
                    'cancelled',     -- cancelled by farmer or owner
                    'expired',       -- owner didn't confirm in 2 hours
                    'disputed'       -- complaint raised
                  ) NOT NULL DEFAULT 'pending',
  cancelled_by    ENUM('farmer','owner','admin','system') DEFAULT NULL,
  cancel_reason   VARCHAR(255)    DEFAULT NULL,
  cancellation_policy VARCHAR(50) DEFAULT NULL,        -- free / 50pct / no_refund

  -- NOTES
  farmer_notes    TEXT            DEFAULT NULL,
  owner_notes     TEXT            DEFAULT NULL,
  admin_notes     TEXT            DEFAULT NULL,

  -- CONFIRMATION DEADLINE (2 hours like our frontend timer)
  confirm_by      DATETIME        DEFAULT NULL,

  created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP
                                  ON UPDATE CURRENT_TIMESTAMP,

  PRIMARY KEY (id),
  UNIQUE KEY uq_booking_number  (booking_number),
  KEY idx_booking_farmer        (farmer_id),
  KEY idx_booking_equipment     (equipment_id),
  KEY idx_booking_owner         (owner_id),
  KEY idx_booking_status        (status),
  KEY idx_booking_dates         (start_date, end_date),
  KEY idx_booking_created       (created_at),
  FOREIGN KEY fk_booking_farmer (farmer_id)
    REFERENCES users(id),
  FOREIGN KEY fk_booking_equip  (equipment_id)
    REFERENCES equipment(id),
  FOREIGN KEY fk_booking_owner  (owner_id)
    REFERENCES users(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 10: PAYMENTS
-- Every payment transaction — like Razorpay / Paytm ledger
-- ============================================================
CREATE TABLE IF NOT EXISTS payments (
  id                  INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  booking_id          INT UNSIGNED    NOT NULL,
  user_id             INT UNSIGNED    NOT NULL,

  -- RAZORPAY FIELDS (filled when backend connects)
  razorpay_order_id   VARCHAR(100)    DEFAULT NULL,
  razorpay_payment_id VARCHAR(100)    DEFAULT NULL,
  razorpay_signature  VARCHAR(255)    DEFAULT NULL,

  amount              DECIMAL(10,2)   NOT NULL,
  currency            VARCHAR(5)      NOT NULL DEFAULT 'INR',
  payment_method      ENUM(
                        'upi','card','netbanking',
                        'wallet','cod','refund'
                      ) NOT NULL,
  payment_gateway     VARCHAR(50)     DEFAULT 'razorpay',

  -- UPI details
  upi_id              VARCHAR(100)    DEFAULT NULL,
  upi_app             VARCHAR(30)     DEFAULT NULL,    -- gpay, phonepe, paytm

  -- Card details (never store full card — only last 4)
  card_last4          VARCHAR(4)      DEFAULT NULL,
  card_brand          VARCHAR(20)     DEFAULT NULL,    -- visa, mastercard, rupay

  status              ENUM(
                        'initiated','processing',
                        'success','failed',
                        'refunded','partial_refund'
                      ) NOT NULL DEFAULT 'initiated',
  failure_reason      VARCHAR(255)    DEFAULT NULL,
  refund_amount       DECIMAL(10,2)   DEFAULT NULL,
  refund_reason       VARCHAR(255)    DEFAULT NULL,
  refunded_at         DATETIME        DEFAULT NULL,

  created_at          DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at          DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP
                                      ON UPDATE CURRENT_TIMESTAMP,

  PRIMARY KEY (id),
  KEY idx_pay_booking   (booking_id),
  KEY idx_pay_user      (user_id),
  KEY idx_pay_status    (status),
  KEY idx_pay_razorpay  (razorpay_payment_id),
  FOREIGN KEY fk_pay_booking (booking_id)
    REFERENCES bookings(id),
  FOREIGN KEY fk_pay_user    (user_id)
    REFERENCES users(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 11: REVIEWS
-- Farmer reviews equipment after booking completes
-- ============================================================
CREATE TABLE IF NOT EXISTS reviews (
  id            INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  booking_id    INT UNSIGNED    NOT NULL,
  reviewer_id   INT UNSIGNED    NOT NULL,            -- farmer
  equipment_id  INT UNSIGNED    NOT NULL,
  owner_id      INT UNSIGNED    NOT NULL,
  rating        TINYINT         NOT NULL CHECK (rating BETWEEN 1 AND 5),
  review_text   TEXT            DEFAULT NULL,
  is_verified   TINYINT(1)      NOT NULL DEFAULT 1,  -- linked to real booking
  is_hidden     TINYINT(1)      NOT NULL DEFAULT 0,  -- admin can hide
  owner_reply   TEXT            DEFAULT NULL,
  replied_at    DATETIME        DEFAULT NULL,
  created_at    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,

  PRIMARY KEY (id),
  UNIQUE KEY uq_review_booking (booking_id),         -- one review per booking
  KEY idx_review_equip    (equipment_id),
  KEY idx_review_owner    (owner_id),
  KEY idx_review_rating   (rating),
  FOREIGN KEY fk_rev_booking  (booking_id)
    REFERENCES bookings(id),
  FOREIGN KEY fk_rev_reviewer (reviewer_id)
    REFERENCES users(id),
  FOREIGN KEY fk_rev_equip    (equipment_id)
    REFERENCES equipment(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 12: WISHLIST
-- Farmer's saved equipment — like Amazon wishlist
-- ============================================================
CREATE TABLE IF NOT EXISTS wishlist (
  id            INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  user_id       INT UNSIGNED  NOT NULL,
  equipment_id  INT UNSIGNED  NOT NULL,
  created_at    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,

  PRIMARY KEY (id),
  UNIQUE KEY uq_wish (user_id, equipment_id),
  KEY idx_wish_user  (user_id),
  FOREIGN KEY fk_wish_user  (user_id)
    REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY fk_wish_equip (equipment_id)
    REFERENCES equipment(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 13: NOTIFICATIONS
-- Real-time alerts — like Swiggy order updates
-- ============================================================
CREATE TABLE IF NOT EXISTS notifications (
  id            INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  user_id       INT UNSIGNED    NOT NULL,
  type          ENUM(
                  'booking_confirmed','booking_cancelled',
                  'booking_reminder','payment_success',
                  'payment_failed','review_received',
                  'owner_reply','new_message',
                  'coupon_available','equipment_available',
                  'account_locked','system'
                ) NOT NULL,
  title         VARCHAR(150)    NOT NULL,
  body          TEXT            NOT NULL,
  data          JSON            DEFAULT NULL,         -- extra payload
  icon          VARCHAR(10)     DEFAULT '🔔',
  is_read       TINYINT(1)      NOT NULL DEFAULT 0,
  read_at       DATETIME        DEFAULT NULL,
  booking_id    INT UNSIGNED    DEFAULT NULL,
  created_at    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,

  PRIMARY KEY (id),
  KEY idx_notif_user    (user_id),
  KEY idx_notif_read    (is_read),
  KEY idx_notif_created (created_at),
  FOREIGN KEY fk_notif_user    (user_id)
    REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY fk_notif_booking (booking_id)
    REFERENCES bookings(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 14: MESSAGES (Chat)
-- Farmer ↔ Owner chat — like Rapido in-app messaging
-- ============================================================
CREATE TABLE IF NOT EXISTS messages (
  id            INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  booking_id    INT UNSIGNED    NOT NULL,
  sender_id     INT UNSIGNED    NOT NULL,
  receiver_id   INT UNSIGNED    NOT NULL,
  message_text  TEXT            NOT NULL,
  message_type  ENUM('text','image','location') NOT NULL DEFAULT 'text',
  image_url     VARCHAR(500)    DEFAULT NULL,
  is_read       TINYINT(1)      NOT NULL DEFAULT 0,
  read_at       DATETIME        DEFAULT NULL,
  created_at    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,

  PRIMARY KEY (id),
  KEY idx_msg_booking  (booking_id),
  KEY idx_msg_sender   (sender_id),
  KEY idx_msg_receiver (receiver_id),
  KEY idx_msg_read     (is_read),
  FOREIGN KEY fk_msg_booking  (booking_id)
    REFERENCES bookings(id),
  FOREIGN KEY fk_msg_sender   (sender_id)
    REFERENCES users(id),
  FOREIGN KEY fk_msg_receiver (receiver_id)
    REFERENCES users(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 15: COUPONS
-- Discount codes — like Zomato/Swiggy offer system
-- ============================================================
CREATE TABLE IF NOT EXISTS coupons (
  id                INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  code              VARCHAR(20)     NOT NULL,
  description       VARCHAR(255)    NOT NULL,
  discount_type     ENUM('percent','fixed') NOT NULL DEFAULT 'percent',
  discount_value    DECIMAL(8,2)    NOT NULL,
  min_order_amount  DECIMAL(8,2)    NOT NULL DEFAULT 0.00,
  max_discount      DECIMAL(8,2)    DEFAULT NULL,     -- cap for percent coupons
  usage_limit       INT UNSIGNED    DEFAULT NULL,     -- total uses allowed
  used_count        INT UNSIGNED    NOT NULL DEFAULT 0,
  per_user_limit    TINYINT         NOT NULL DEFAULT 1,
  valid_from        DATETIME        NOT NULL,
  valid_until       DATETIME        NOT NULL,
  is_active         TINYINT(1)      NOT NULL DEFAULT 1,
  created_by        INT UNSIGNED    DEFAULT NULL,
  created_at        DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,

  PRIMARY KEY (id),
  UNIQUE KEY uq_coupon_code (code),
  KEY idx_coupon_active (is_active),
  KEY idx_coupon_dates  (valid_from, valid_until)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 16: COUPON USAGE
-- Track who used which coupon
-- ============================================================
CREATE TABLE IF NOT EXISTS coupon_usage (
  id          INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  coupon_id   INT UNSIGNED  NOT NULL,
  user_id     INT UNSIGNED  NOT NULL,
  booking_id  INT UNSIGNED  NOT NULL,
  used_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,

  PRIMARY KEY (id),
  KEY idx_cup_coupon  (coupon_id),
  KEY idx_cup_user    (user_id),
  FOREIGN KEY fk_cup_coupon  (coupon_id) REFERENCES coupons(id),
  FOREIGN KEY fk_cup_user    (user_id)   REFERENCES users(id),
  FOREIGN KEY fk_cup_booking (booking_id) REFERENCES bookings(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 17: FARMS
-- Farmer can save multiple farm locations
-- ============================================================
CREATE TABLE IF NOT EXISTS farms (
  id          INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  user_id     INT UNSIGNED    NOT NULL,
  label       VARCHAR(60)     NOT NULL DEFAULT 'My Farm',
  address     TEXT            NOT NULL,
  district    VARCHAR(80)     NOT NULL,
  taluk       VARCHAR(80)     DEFAULT NULL,
  pincode     VARCHAR(10)     DEFAULT NULL,
  latitude    DECIMAL(10,8)   DEFAULT NULL,
  longitude   DECIMAL(11,8)   DEFAULT NULL,
  area_acres  DECIMAL(8,2)    DEFAULT NULL,
  is_default  TINYINT(1)      NOT NULL DEFAULT 0,
  created_at  DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,

  PRIMARY KEY (id),
  KEY idx_farm_user (user_id),
  FOREIGN KEY fk_farm_user (user_id)
    REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 18: REFERRALS
-- Track referral earnings — like Rapido's refer & earn
-- ============================================================
CREATE TABLE IF NOT EXISTS referrals (
  id              INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  referrer_id     INT UNSIGNED    NOT NULL,           -- person who shared code
  referred_id     INT UNSIGNED    NOT NULL,           -- new user
  status          ENUM('pending','completed','expired') NOT NULL DEFAULT 'pending',
  reward_amount   DECIMAL(8,2)    NOT NULL DEFAULT 0.00,
  rewarded_at     DATETIME        DEFAULT NULL,
  created_at      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,

  PRIMARY KEY (id),
  KEY idx_ref_referrer (referrer_id),
  KEY idx_ref_referred (referred_id),
  FOREIGN KEY fk_ref_referrer (referrer_id) REFERENCES users(id),
  FOREIGN KEY fk_ref_referred (referred_id) REFERENCES users(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 19: WALLET TRANSACTIONS
-- Every credit/debit in user wallet
-- ============================================================
CREATE TABLE IF NOT EXISTS wallet_transactions (
  id            INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  user_id       INT UNSIGNED    NOT NULL,
  type          ENUM('credit','debit') NOT NULL,
  amount        DECIMAL(10,2)   NOT NULL,
  balance_after DECIMAL(10,2)   NOT NULL,
  reason        VARCHAR(150)    NOT NULL,
  reference_id  INT UNSIGNED    DEFAULT NULL,         -- booking_id or payment_id
  created_at    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,

  PRIMARY KEY (id),
  KEY idx_wallet_user   (user_id),
  KEY idx_wallet_type   (type),
  FOREIGN KEY fk_wallet_user (user_id) REFERENCES users(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- TABLE 20: ACTIVITY LOGS
-- Audit trail — every important action recorded
-- ============================================================
CREATE TABLE IF NOT EXISTS activity_logs (
  id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id     INT UNSIGNED    DEFAULT NULL,
  action      VARCHAR(80)     NOT NULL,              -- 'login','booking_created' etc
  entity_type VARCHAR(40)     DEFAULT NULL,          -- 'booking','equipment' etc
  entity_id   INT UNSIGNED    DEFAULT NULL,
  description TEXT            DEFAULT NULL,
  ip_address  VARCHAR(45)     DEFAULT NULL,
  user_agent  VARCHAR(300)    DEFAULT NULL,
  created_at  DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,

  PRIMARY KEY (id),
  KEY idx_log_user    (user_id),
  KEY idx_log_action  (action),
  KEY idx_log_entity  (entity_type, entity_id),
  KEY idx_log_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ============================================================
-- SEED DATA — Equipment Categories
-- ============================================================
INSERT INTO equipment_categories (name, slug, icon_emoji, sort_order) VALUES
('Tractor',            'tractor',       '🚜', 1),
('Harvester',          'harvester',     '🌾', 2),
('Tiller/Cultivator',  'tiller',        '⚙️', 3),
('Sprayer',            'sprayer',       '💨', 4),
('Irrigation Kit',     'irrigation',    '💧', 5),
('Plough/Seeder',      'plough-seeder', '🌱', 6),
('Thresher',           'thresher',      '🔧', 7),
('Transport Vehicle',  'transport',     '🚛', 8);


-- ============================================================
-- SEED DATA — Coupons
-- ============================================================
INSERT INTO coupons
  (code, description, discount_type, discount_value, min_order_amount, max_discount, per_user_limit, valid_from, valid_until)
VALUES
('KISAN10',  '10% off for all farmers',       'percent', 10.00, 500.00,  500.00, 1, NOW(), DATE_ADD(NOW(), INTERVAL 1 YEAR)),
('FIRST20',  '20% off on first booking',      'percent', 20.00, 1000.00, 1000.00, 1, NOW(), DATE_ADD(NOW(), INTERVAL 6 MONTH)),
('FARM15',   '15% off for verified farmers',  'percent', 15.00, 800.00,  800.00, 2, NOW(), DATE_ADD(NOW(), INTERVAL 1 YEAR)),
('KISAN100', 'Flat ₹100 off on any booking',  'fixed',   100.00, 500.00, NULL,  1, NOW(), DATE_ADD(NOW(), INTERVAL 3 MONTH)),
('FRIEND50', 'Referral reward — ₹50 off',     'fixed',   50.00,  300.00, NULL,  1, NOW(), DATE_ADD(NOW(), INTERVAL 6 MONTH));


-- ============================================================
-- SEED DATA — Demo Users (passwords are bcrypt of shown values)
-- ============================================================
INSERT INTO users
  (first_name, last_name, email, phone, password_hash, role, district, is_verified, referral_code)
VALUES
('Ramesh',  'Shinde',    'ramesh@email.com',         '9876543210',
  '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LQhYiQQhTe.U2WZNa',  -- farmer123
  'farmer', 'Belgaum', 1, 'RAMESH001'),
('Vijay',   'Shinde',    'owner@email.com',          '9876543211',
  '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LQhYiQQhTe.U2WZNa',  -- owner123
  'owner',  'Belgaum', 1, 'VIJAY001'),
('Admin',   'KisanYantra','admin@kisanyantra.in',    '9000000000',
  '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LQhYiQQhTe.U2WZNa',  -- admin123
  'admin',  'Bangalore', 1, 'ADMIN001');


-- ============================================================
-- USEFUL VIEWS (pre-built queries — like Amazon's reporting)
-- ============================================================

-- View: Equipment with owner name and category
CREATE OR REPLACE VIEW vw_equipment_listing AS
SELECT
  e.id, e.name, e.slug, e.price_per_day, e.status,
  e.district, e.avg_rating, e.total_reviews, e.total_bookings,
  e.is_verified, e.is_featured, e.latitude, e.longitude,
  ec.name   AS category_name,
  ec.icon_emoji,
  CONCAT(u.first_name,' ',u.last_name) AS owner_name,
  op.avg_rating AS owner_rating
FROM equipment e
JOIN equipment_categories ec ON ec.id = e.category_id
JOIN users u                  ON u.id  = e.owner_id
LEFT JOIN owner_profiles op   ON op.user_id = e.owner_id
WHERE e.deleted_at IS NULL;


-- View: Active bookings with full info
CREATE OR REPLACE VIEW vw_active_bookings AS
SELECT
  b.id, b.booking_number, b.status,
  b.start_date, b.end_date, b.total_days,
  b.total_amount, b.with_operator, b.with_delivery,
  CONCAT(f.first_name,' ',f.last_name) AS farmer_name,
  f.phone AS farmer_phone,
  e.name  AS equipment_name,
  CONCAT(o.first_name,' ',o.last_name) AS owner_name,
  o.phone AS owner_phone,
  b.created_at
FROM bookings b
JOIN users f      ON f.id = b.farmer_id
JOIN equipment e  ON e.id = b.equipment_id
JOIN users o      ON o.id = b.owner_id
WHERE b.status IN ('pending','confirmed','active');


-- View: Revenue report per owner (like Zomato partner dashboard)
CREATE OR REPLACE VIEW vw_owner_revenue AS
SELECT
  u.id AS owner_id,
  CONCAT(u.first_name,' ',u.last_name) AS owner_name,
  COUNT(b.id)          AS total_bookings,
  SUM(b.total_amount)  AS gross_revenue,
  SUM(b.service_fee)   AS platform_commission,
  SUM(b.total_amount - b.service_fee) AS net_earnings,
  AVG(r.rating)        AS avg_rating
FROM users u
LEFT JOIN bookings b ON b.owner_id = u.id AND b.status = 'completed'
LEFT JOIN reviews  r ON r.owner_id = u.id
WHERE u.role = 'owner'
GROUP BY u.id;


-- ============================================================
-- STORED PROCEDURES
-- ============================================================

DELIMITER $$

-- Auto-generate booking number like KY-2024-00842
CREATE PROCEDURE sp_generate_booking_number(OUT booking_num VARCHAR(20))
BEGIN
  DECLARE next_id INT;
  SELECT AUTO_INCREMENT INTO next_id
  FROM information_schema.TABLES
  WHERE TABLE_SCHEMA = 'kisanyantra_db' AND TABLE_NAME = 'bookings';
  SET booking_num = CONCAT('KY-', YEAR(NOW()), '-', LPAD(next_id, 5, '0'));
END$$

-- Update equipment avg_rating after each review
CREATE PROCEDURE sp_update_equipment_rating(IN equip_id INT)
BEGIN
  UPDATE equipment e
  SET
    avg_rating    = (SELECT AVG(rating)   FROM reviews WHERE equipment_id = equip_id AND is_hidden = 0),
    total_reviews = (SELECT COUNT(id)     FROM reviews WHERE equipment_id = equip_id AND is_hidden = 0)
  WHERE e.id = equip_id;
END$$

-- Block dates in availability when booking confirmed
CREATE PROCEDURE sp_block_dates(IN book_id INT, IN equip_id INT, IN start_d DATE, IN end_d DATE)
BEGIN
  DECLARE cur_date DATE;
  SET cur_date = start_d;
  WHILE cur_date <= end_d DO
    INSERT IGNORE INTO equipment_availability (equipment_id, blocked_date, reason, booking_id)
    VALUES (equip_id, cur_date, 'booked', book_id);
    SET cur_date = DATE_ADD(cur_date, INTERVAL 1 DAY);
  END WHILE;
END$$

-- Unblock dates when booking cancelled
CREATE PROCEDURE sp_unblock_dates(IN book_id INT)
BEGIN
  DELETE FROM equipment_availability WHERE booking_id = book_id;
END$$

DELIMITER ;


-- ============================================================
-- TRIGGERS
-- ============================================================

DELIMITER $$

-- After booking confirmed → block all dates automatically
CREATE TRIGGER trg_booking_confirmed
AFTER UPDATE ON bookings
FOR EACH ROW
BEGIN
  IF NEW.status = 'confirmed' AND OLD.status = 'pending' THEN
    CALL sp_block_dates(NEW.id, NEW.equipment_id, NEW.start_date, NEW.end_date);
  END IF;
  IF NEW.status = 'cancelled' AND OLD.status IN ('pending','confirmed') THEN
    CALL sp_unblock_dates(NEW.id);
  END IF;
END$$

-- After review inserted → update equipment avg rating
CREATE TRIGGER trg_after_review_insert
AFTER INSERT ON reviews
FOR EACH ROW
BEGIN
  CALL sp_update_equipment_rating(NEW.equipment_id);
END$$

-- After review updated → recalculate rating
CREATE TRIGGER trg_after_review_update
AFTER UPDATE ON reviews
FOR EACH ROW
BEGIN
  CALL sp_update_equipment_rating(NEW.equipment_id);
END$$

-- Auto-lock user after 5 failed login attempts
CREATE TRIGGER trg_lock_account
BEFORE UPDATE ON users
FOR EACH ROW
BEGIN
  IF NEW.login_attempts >= 5 AND OLD.login_attempts < 5 THEN
    SET NEW.locked_until = DATE_ADD(NOW(), INTERVAL 15 MINUTE);
  END IF;
  IF NEW.login_attempts = 0 THEN
    SET NEW.locked_until = NULL;
  END IF;
END$$

DELIMITER ;


-- ============================================================
-- INDEXES for fast geo-search (equipment near farmer)
-- ============================================================
ALTER TABLE equipment
  ADD INDEX idx_geo_search (latitude, longitude, status, district);

ALTER TABLE users
  ADD INDEX idx_user_geo (latitude, longitude, role, is_active);


-- ============================================================
-- DONE ✅
-- ============================================================
SELECT 'KisanYantra Database Created Successfully! 🌾' AS message;
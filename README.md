# KisanYantra — Project Structure

```
agri-rent-system/
│
├── backend/
│   ├── app.py                    # Flask app entry point
│   ├── config.py                 # Environment config
│   ├── database.py               # MySQL connection pool
│   ├── routes/
│   │   ├── auth.py               # Auth: register, login, OTP, JWT
│   │   ├── equipment.py          # Equipment CRUD, categories, wishlist
│   │   ├── booking.py            # Booking flow, confirm, cancel, review
│   │   ├── payment.py            # Razorpay, UPI QR, COD
│   │   ├── tracking.py           # Amazon-style tracking timeline
│   │   ├── weather.py            # Live weather API + 5-day forecast
│   │   ├── notifications.py      # Notifications CRUD
│   │   ├── location.py           # GPS nearby, 31 Karnataka districts
│   │   ├── upload.py             # Image upload (equipment, profile)
│   │   ├── admin.py              # Admin panel: users, equipment, banners
│   │   └── seller.py             # Seller dashboard: revenue, inventory
│   ├── utils/
│   │   ├── helpers.py            # success/error helpers, price calc, OTP
│   │   └── validators.py         # Email, phone, password validation
│   ├── static/                   # Static files served by Flask
│   └── venv/                     # Python virtual environment
│
├── frontend/
│   ├── index.html                # Landing page with hero, CTAs, features
│   ├── js/
│   │   ├── api.js                # Central API connector (Auth, Equipment, etc.)
│   │   └── translations.js       # i18n: EN, KN (Kannada), HI, TA, TE
│   └── pages/
│       ├── login.html            # OTP login + Google auth + email
│       ├── register.html         # Registration with role selection
│       ├── equipment.html        # Browse equipment with filters, search, nearby
│       ├── equipment-detail.html # Equipment detail with booking flow
│       ├── dashboard.html        # Main dashboard: stats, bookings, weather
│       ├── rental-history.html   # Past bookings with filter tabs
│       ├── wishlist.html         # Saved equipment list
│       ├── profile.html          # User profile with farmer/owner sections
│       ├── settings.html         # Account, language, notifications, security
│       ├── help.html             # FAQs, support, chat
│       ├── admin/                # Admin panel pages
│       │   ├── dashboard.html    # Admin stats, revenue graph
│       │   ├── users.html        # User management, ban, verify
│       │   ├── equipment.html    # Equipment management
│       │   ├── orders.html       # Order management, refunds
│       │   └── banners.html     # Home page banner management
│       └── seller/               # Seller/owner panel pages
│           ├── dashboard.html    # Seller stats, revenue
│           ├── products.html     # Manage equipment listings
│           └── wallet.html       # Withdrawal, payment history
│
└── README.md
```

## API Structure

```
AUTH:
  POST /api/auth/register        → Register farmer/owner
  POST /api/auth/login           → Login with role check
  POST /api/auth/send-otp        → Send SMS OTP
  POST /api/auth/verify-otp      → Verify OTP → JWT
  POST /api/auth/forgot-password → Send reset link
  POST /api/auth/reset-password  → Reset password
  GET  /api/auth/me              → Current user info
  POST /api/auth/refresh         → Refresh JWT
  POST /api/auth/logout          → Logout

LOCATION:
  GET  /api/location/nearby      → GPS → nearby equipment
  POST /api/location/save        → Save farmer GPS to DB
  GET  /api/location/districts   → All 31 Karnataka districts

EQUIPMENT:
  GET  /api/equipment            → Browse with all filters + pagination
  POST /api/equipment           → Owner lists equipment
  GET  /api/equipment/<id>       → Full detail + reviews
  GET  /api/equipment/categories → All 8 categories
  POST /api/equipment/<id>/wishlist → Toggle wishlist
  GET  /api/equipment/wishlist   → My saved equipment

BOOKINGS:
  POST /api/bookings             → Create booking + price calculation
  GET  /api/bookings             → My bookings list with pagination
  GET  /api/bookings/<id>        → Full booking detail
  POST /api/bookings/<id>/confirm → Owner confirms
  POST /api/bookings/<id>/cancel  → Cancel booking + refund
  POST /api/bookings/<id>/review  → Post-rental review

TRACKING:
  GET  /api/tracking/<id>        → Amazon-style 6-step timeline
  POST /api/tracking/<id>/dispatch → Owner marks dispatched
  POST /api/tracking/<id>/complete  → Owner marks completed

PAYMENT:
  POST /api/payment/create-order  → Create Razorpay order
  POST /api/payment/verify         → Verify payment signature
  GET  /api/payment/upiqr/<id>    → Get UPI QR code
  POST /api/payment/upicheck       → Poll UPI payment status
  POST /api/payment/cod-confirm     → COD confirmation
  GET  /api/payment/history        → Transaction history

UPLOAD:
  POST /api/upload/equipment-images → Equipment photos (6 max)
  POST /api/upload/profile-photo    → Profile picture
  POST /api/upload/documents        → Aadhar / RC book

WEATHER:
  GET  /api/weather               → Live weather + 5-day forecast

NOTIFICATIONS:
  GET  /api/notifications         → All notifications
  POST /api/notifications/read-all → Mark all read

ADMIN:
  GET  /api/admin/stats           → Dashboard stats
  GET  /api/admin/users           → User list with pagination
  PUT  /api/admin/users/<id>/ban  → Ban/unban user
  GET  /api/admin/bookings        → All bookings
  GET  /api/admin/equipment       → All equipment
  PUT  /api/admin/equipment/<id>/verify → Verify equipment
  GET  /api/admin/banners          → Home page banners
  POST /api/admin/banners          → Add banner
  DELETE /api/admin/banners/<id>   → Delete banner

SELLER:
  GET  /api/seller/stats          → Seller dashboard stats
  GET  /api/seller/equipment       → Seller's equipment list
  GET  /api/seller/bookings        → Incoming bookings
  GET  /api/seller/wallet          → Wallet balance + transactions
  POST /api/seller/withdraw        → Request withdrawal

WEBSOCKET:
  join_booking    → Join booking chat room
  send_message    → Send/receive chat
  tracking_update → Live status push
```

## Database Tables (MySQL)

```
users                → id, first_name, last_name, email, phone, password_hash,
                       role, district, avatar_emoji, is_verified, is_active, is_banned,
                       wallet_balance, referral_code, login_attempts, locked_until,
                       latitude, longitude, created_at, last_login_at

farmer_profiles      → user_id, farm_size_acres, crop_type, seasons_per_yr
owner_profiles       → user_id, business_name, gst_number, avg_rating

equipment            → id, owner_id, category_id, name, description, price_per_day,
                       status, district, latitude, longitude, is_verified, is_active,
                       engine_power_hp, registration_number, brand, model,
                       min_rental_days, max_rental_days, delivery_radius_km, delivery_charge,
                       operator_available, operator_charge, security_deposit, avg_rating, total_reviews

equipment_categories → id, name, icon_emoji, slug, description

equipment_images     → equipment_id, image_url, is_primary, sort_order

equipment_availability → equipment_id, blocked_date

bookings             → id, booking_number, farmer_id, owner_id, equipment_id,
                       start_date, end_date, total_days, price_per_day,
                       with_operator, with_delivery, delivery_address,
                       base_amount, operator_amount, delivery_amount,
                       discount_amount, service_fee, total_amount,
                       status, coupon_code, confirmed_at, cancelled_at

payments             → booking_id, amount, payment_method, status, razorpay_order_id,
                       razorpay_payment_id, upi_id, created_at

reviews              → booking_id, reviewer_id, equipment_id, owner_id, rating, review_text

coupons              → code, discount_type, discount_value, min_order_amount,
                       max_discount, usage_limit, used_count, per_user_limit,
                       valid_from, valid_until, is_active

notifications        → user_id, type, title, body, booking_id, is_read, created_at

messages             → booking_id, sender_id, receiver_id, message_text, created_at

coupon_usage         → coupon_id, user_id, booking_id

admin_logs           → admin_id, action, target_type, target_id, details, created_at
```

## Pages & Navigation Flow

```
Splash → Login
          ↓
       Register (Farmer / Owner)
          ↓
   ┌──────────────────────────────────────┐
   ↓                                      ↓
FARMER PATH                           OWNER PATH
   ↓                                      ↓
Equipment Browse                     Seller Dashboard
   ↓                                      ↓
Equipment Detail → Book            Manage Products → Add Equipment
   ↓                                      ↓
Payment (UPI/Card/COD)              View Incoming Bookings
   ↓                                      ↓
Booking Confirmed                   Confirm / Dispatch
   ↓                                      ↓
Track (Amazon-style) → Complete → Review
   ↓                                      ↓
Rental History                        Wallet / Withdraw
   ↓
Profile / Settings / Help
```

## Features Checklist

✅ Auto location fetch + nearby tools
✅ Equipment upload with registration number (like Rapido)
✅ Logout in navbar
✅ Real OTP + phone verification
✅ UPI payment with QR code
✅ Amazon-style delivery tracking timeline
✅ WebSocket real-time updates
✅ 4 language support (EN, KN, HI, TA, TE)
✅ All 31 Karnataka districts
✅ Equipment categories + filters
✅ Wishlist functionality
✅ Booking cancellation with refund policy
✅ Review/rating system
✅ Weather widget with farming tips
✅ Notifications panel
✅ Profile for farmer/owner
✅ Settings page
✅ Rental history page
✅ Admin panel (stats, users, equipment, orders, banners)
✅ Seller/owner panel (revenue, inventory, wallet)
✅ Help & Support page
✅ Dark mode toggle
✅ Mobile responsive design
✅ Compare equipment feature
✅ Coupon system
✅ Wallet balance

## Images Needed
- Tractor photos (5-6 different models: Mahindra, John Deere, Kubota, etc.)
- Harvester photos
- Equipment icons (tiller, sprayer, irrigation, plough, seeder)
- Profile avatars (farmer, owner)
- Dashboard widget illustrations
- Payment QR code samples
- Background/wheat field images
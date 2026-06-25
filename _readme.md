# KisanYantra Admin Panel

## Pages

### 1. Admin Dashboard (dashboard.html)
- Revenue graph (weekly/monthly)
- Total orders, users, equipment, revenue stats
- Recent activity feed
- Quick actions (verify users, manage orders)

### 2. User Management (users.html)
- List all users with pagination (farmers + owners)
- Search by name, email, phone
- Filter by role (farmer/owner)
- View user details
- Ban/unban users
- Verify owner accounts
- View booking history per user

### 3. Equipment Management (equipment.html)
- List all equipment with pagination
- Search by name, district
- Filter by category, availability
- Verify/unverify equipment
- Delete inappropriate listings
- View reports per equipment

### 4. Order Management (orders.html)
- All bookings with filters (status, date)
- Update booking status
- Process refunds
- View payment details
- Export to CSV

### 5. Banner Management (banners.html)
- Upload home page banners
- Set banner order, active/inactive
- Preview banners
- Delete banners

---

## API Endpoints

```
GET  /api/admin/stats             → Dashboard stats (revenue, counts)
GET  /api/admin/users             → Paginated user list
PUT  /api/admin/users/<id>/ban    → Ban/unban user
PUT  /api/admin/users/<id>/verify → Verify owner
GET  /api/admin/bookings          → All bookings with filters
PUT  /api/admin/bookings/<id>/status → Update booking status
GET  /api/admin/equipment         → All equipment
PUT  /api/admin/equipment/<id>/verify → Verify equipment
DELETE /api/admin/equipment/<id>  → Remove equipment
GET  /api/admin/banners          → Home page banners
POST /api/admin/banners           → Add banner
PUT  /api/admin/banners/<id>     → Update banner
DELETE /api/admin/banners/<id>    → Delete banner
GET  /api/admin/coupons           → Coupon list
POST /api/admin/coupons           → Create coupon
```

---

## Database Additions

```sql
admin_logs:
  admin_id, action, target_type, target_id, ip_address, created_at

banners:
  id, title, subtitle, image_url, link_url, sort_order, is_active, created_at

admin_users:
  id, email, password_hash, name, role (super_admin/sub_admin), created_at
```
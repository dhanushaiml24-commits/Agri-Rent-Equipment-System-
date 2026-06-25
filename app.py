"""
KisanYantra — Flask Backend v2.0
Run: python app.py
"""
from flask import Flask, jsonify, request
from flask_cors import CORS
from flask_jwt_extended import JWTManager
from flask_bcrypt import Bcrypt
from flask_socketio import SocketIO, emit, join_room
from datetime import timedelta
from config import Config

app = Flask(__name__, static_folder='static')

app.config['SECRET_KEY']                = Config.SECRET_KEY
app.config['JWT_SECRET_KEY']            = Config.JWT_SECRET_KEY
app.config['JWT_ACCESS_TOKEN_EXPIRES']  = timedelta(seconds=Config.JWT_ACCESS_TOKEN_EXPIRES)
app.config['JWT_REFRESH_TOKEN_EXPIRES'] = timedelta(seconds=Config.JWT_REFRESH_TOKEN_EXPIRES)
app.config['JWT_TOKEN_LOCATION']        = ['headers']
app.config['JWT_HEADER_NAME']           = 'Authorization'
app.config['JWT_HEADER_TYPE']           = 'Bearer'
app.config['MAX_CONTENT_LENGTH']        = 10 * 1024 * 1024  # 10MB

# ── Extensions ─────────────────────────────────────────
CORS(app, resources={r"/api/*": {
    "origins": [
        "http://localhost:5500",
        "http://127.0.0.1:5500",
        "http://localhost:3000",
        "http://127.0.0.1:3000",
        "http://localhost:8080",
        "http://127.0.0.1:8080",
        "null",
    ],
    "supports_credentials": True,
    "allow_headers": ["Content-Type", "Authorization"],
}})

jwt      = JWTManager(app)
bcrypt   = Bcrypt(app)
socketio = SocketIO(app, cors_allowed_origins="*", async_mode='eventlet')

# ── Register Blueprints ────────────────────────────────
from routes.auth          import auth_bp
from routes.equipment     import equipment_bp
from routes.booking       import booking_bp
from routes.payment       import payment_bp
from routes.weather       import weather_bp
from routes.notifications import notifications_bp
from routes.upload        import upload_bp
from routes.tracking      import tracking_bp
from routes.location      import location_bp
from routes.special        import special_bp
from routes.features       import features_bp

app.register_blueprint(auth_bp,          url_prefix='/api/auth')
app.register_blueprint(equipment_bp,     url_prefix='/api/equipment')
app.register_blueprint(booking_bp,       url_prefix='/api/bookings')
app.register_blueprint(payment_bp,       url_prefix='/api/payment')
app.register_blueprint(weather_bp,       url_prefix='/api/weather')
app.register_blueprint(notifications_bp, url_prefix='/api/notifications')
app.register_blueprint(upload_bp,        url_prefix='/api/upload')
app.register_blueprint(tracking_bp,      url_prefix='/api/tracking')
app.register_blueprint(location_bp,      url_prefix='/api/location')
app.register_blueprint(special_bp,       url_prefix='/api/special')
app.register_blueprint(features_bp,      url_prefix='/api/features')

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# HEALTH CHECK
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
@app.route('/api/health')
def health():
    from database import query
    try:
        query("SELECT 1", fetch='one')
        db = "connected"
    except Exception as e:
        db = f"disconnected: {e}"
    return jsonify({
        "status":   "running",
        "message":  "KisanYantra API is live 🌾",
        "database": db,
        "version":  "2.0.0",
    })

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# JWT ERROR HANDLERS
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
@jwt.unauthorized_loader
def unauthorized(r):
    return jsonify({"success": False, "message": "Login required."}), 401

@jwt.expired_token_loader
def expired(h, p):
    return jsonify({"success": False, "message": "Session expired. Please login again."}), 401

@jwt.invalid_token_loader
def invalid(r):
    return jsonify({"success": False, "message": "Invalid token."}), 422

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# GLOBAL ERROR HANDLERS
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
@app.errorhandler(404)
def not_found(e):
    return jsonify({"success": False, "message": "Endpoint not found."}), 404

@app.errorhandler(413)
def too_large(e):
    return jsonify({"success": False, "message": "File too large. Max 10MB allowed."}), 413

@app.errorhandler(500)
def server_error(e):
    return jsonify({"success": False, "message": f"Server error: {str(e)}"}), 500

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# WEBSOCKET — Real-time chat + tracking updates
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
@socketio.on('connect')
def on_connect():
    print(f"[WS] Client connected: {request.sid}")

@socketio.on('disconnect')
def on_disconnect():
    print(f"[WS] Client disconnected: {request.sid}")

@socketio.on('join_booking')
def join_booking(data):
    bid = data.get('booking_id')
    if bid:
        join_room(f"booking_{bid}")
        emit('joined', {"room": f"booking_{bid}", "booking_id": bid})

@socketio.on('send_message')
def handle_message(data):
    from database import query
    from datetime import datetime
    bid  = data.get('booking_id')
    sid  = data.get('sender_id')
    rid  = data.get('receiver_id')
    text = data.get('message_text', '').strip()
    if not all([bid, sid, text]):
        return
    query(
        "INSERT INTO messages (booking_id, sender_id, receiver_id, message_text) VALUES (%s,%s,%s,%s)",
        (bid, sid, rid, text), fetch='none', commit=True
    )
    emit('new_message', {
        "booking_id":   bid,
        "sender_id":    sid,
        "message_text": text,
        "time":         datetime.utcnow().strftime('%I:%M %p'),
    }, room=f"booking_{bid}")

@socketio.on('tracking_update')
def push_tracking(data):
    """Owner pushes status change → farmer sees it live."""
    emit('tracking_changed', data, room=f"booking_{data.get('booking_id')}")

@socketio.on('join_owner_room')
def join_owner_room(data):
    """Owners join their personal room to get booking notifications."""
    owner_id = data.get('owner_id')
    if owner_id:
        room = f"owner_{owner_id}"
        join_room(room)
        emit('joined_owner_room', {"room": room, "owner_id": owner_id})
        print(f"[WS] Owner {owner_id} joined room {room}")

def notify_owner_new_booking(owner_id, booking_data):
    """Call this from booking API when a new booking is created."""
    room = f"owner_{owner_id}"
    emit('new_booking_request', booking_data, room=room)
    print(f"[WS] Notified owner {owner_id} of new booking")

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# STARTUP ROUTE LIST
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
def print_routes():
    rows = [
        ("GET",  "/api/health",                       "Health + DB check"),
        ("","","── AUTH ──────────────────────────────────"),
        ("POST", "/api/auth/register",                "Register farmer/owner"),
        ("POST", "/api/auth/login",                   "Login with role check"),
        ("POST", "/api/auth/send-otp",                "Send SMS OTP (Twilio)"),
        ("POST", "/api/auth/verify-otp",              "Verify OTP → JWT"),
        ("POST", "/api/auth/forgot-password",         "Send reset link"),
        ("POST", "/api/auth/reset-password",          "Reset password"),
        ("GET",  "/api/auth/me",                      "Current user info"),
        ("POST", "/api/auth/refresh",                 "Refresh JWT"),
        ("POST", "/api/auth/logout",                  "Logout"),
        ("","","── LOCATION ──────────────────────────────"),
        ("GET",  "/api/location/nearby",              "GPS → nearby equipment"),
        ("POST", "/api/location/save",                "Save farmer GPS"),
        ("GET",  "/api/location/districts",           "Active districts list"),
        ("","","── EQUIPMENT ─────────────────────────────"),
        ("GET",  "/api/equipment",                    "Browse with all filters"),
        ("POST", "/api/equipment",                    "Owner lists equipment"),
        ("GET",  "/api/equipment/<id>",               "Full detail + reviews"),
        ("GET",  "/api/equipment/categories",         "All 8 categories"),
        ("GET",  "/api/equipment/<id>/availability",  "Blocked date list"),
        ("POST", "/api/equipment/<id>/wishlist",      "Toggle wishlist"),
        ("GET",  "/api/equipment/wishlist",           "My saved equipment"),
        ("","","── BOOKINGS ──────────────────────────────"),
        ("POST", "/api/bookings",                     "Create + price calc"),
        ("GET",  "/api/bookings",                     "My bookings list"),
        ("GET",  "/api/bookings/<id>",                "Full booking detail"),
        ("POST", "/api/bookings/<id>/confirm",        "Owner confirms"),
        ("POST", "/api/bookings/<id>/cancel",         "Cancel + refund calc"),
        ("POST", "/api/bookings/<id>/review",         "Post-rental review"),
        ("","","── TRACKING ──────────────────────────────"),
        ("GET",  "/api/tracking/<id>",                "Amazon-style timeline"),
        ("POST", "/api/tracking/<id>/dispatch",       "Owner marks dispatched"),
        ("POST", "/api/tracking/<id>/complete",       "Owner marks completed"),
        ("","","── PAYMENT ───────────────────────────────"),
        ("POST", "/api/payment/create-order",         "Razorpay order"),
        ("POST", "/api/payment/verify",               "Verify signature"),
        ("POST", "/api/payment/cod-confirm",          "COD / UPI confirm"),
        ("POST", "/api/payment/refund",               "Issue refund"),
        ("GET",  "/api/payment/history",              "Transaction history"),
        ("","","── UPLOAD ────────────────────────────────"),
        ("POST", "/api/upload/equipment-images",      "Equipment photos (6 max)"),
        ("POST", "/api/upload/profile-photo",         "Profile picture"),
        ("POST", "/api/upload/documents",             "Aadhar / RC book"),
        ("","","── WEATHER ───────────────────────────────"),
        ("GET",  "/api/weather",                      "Live weather + 5-day"),
        ("","","── NOTIFICATIONS ─────────────────────────"),
        ("GET",  "/api/notifications",                "All notifications"),
        ("POST", "/api/notifications/read-all",       "Mark all read"),
        ("","","── WEBSOCKET ─────────────────────────────"),
        ("WS",   "join_booking",                      "Join booking chat room"),
        ("WS",   "send_message",                      "Send/receive chat"),
        ("WS",   "tracking_update",                   "Live status push"),
    ]
    print("\n" + "="*64)
    print("  KisanYantra API v2.0  ->  http://localhost:5000")
    print("="*64)
    for m, p, d in rows:
        if not m:
            print(f"\n  {d}")
        else:
            print(f"  {m:<5}  {p:<42} {d}")
    print("\n" + "="*64 + "\n")

if __name__ == '__main__':
    # print_routes()  # Temporarily disabled
    print("Starting KisanYantra API on http://localhost:5000")
    socketio.run(app, debug=False, port=Config.PORT, host='0.0.0.0')
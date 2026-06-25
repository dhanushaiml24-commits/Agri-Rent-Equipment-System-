import os
from dotenv import load_dotenv

load_dotenv()

class Config:
    # ── DATABASE ──────────────────────────────────────
    DB_HOST     = os.getenv('DB_HOST',     'localhost')
    DB_USER     = os.getenv('DB_USER',     'root')
    DB_PASSWORD = os.getenv('DB_PASSWORD', 'kisan123')
    DB_NAME     = os.getenv('DB_NAME',     'kisanyantra_db')

    # ── FLASK ─────────────────────────────────────────
    SECRET_KEY  = os.getenv('FLASK_SECRET_KEY', 'dev-secret')
    DEBUG       = os.getenv('FLASK_ENV') == 'development'
    PORT        = int(os.getenv('FLASK_PORT', 5000))

    # ── JWT ───────────────────────────────────────────
    JWT_SECRET_KEY              = os.getenv('JWT_SECRET_KEY')
    JWT_ACCESS_TOKEN_EXPIRES    = int(os.getenv('JWT_ACCESS_EXPIRES_HOURS',  24))  * 3600
    JWT_REFRESH_TOKEN_EXPIRES   = int(os.getenv('JWT_REFRESH_EXPIRES_DAYS',  7))   * 86400

    # ── PAYMENT ───────────────────────────────────────
    RAZORPAY_KEY_ID     = os.getenv('RAZORPAY_KEY_ID')
    RAZORPAY_KEY_SECRET = os.getenv('RAZORPAY_KEY_SECRET')

    # ── APIS ──────────────────────────────────────────
    WEATHER_API_KEY = os.getenv('WEATHER_API_KEY')
    MAPS_API_KEY    = os.getenv('MAPS_API_KEY')

    # ── SMS ───────────────────────────────────────────
    TWILIO_SID   = os.getenv('TWILIO_ACCOUNT_SID')
    TWILIO_TOKEN = os.getenv('TWILIO_AUTH_TOKEN')
    TWILIO_PHONE = os.getenv('TWILIO_PHONE')

    # ── BUSINESS RULES ────────────────────────────────
    SERVICE_FEE_PERCENT  = float(os.getenv('SERVICE_FEE_PERCENT', 5))
    OTP_EXPIRY_MINUTES   = int(os.getenv('OTP_EXPIRY_MINUTES',    10))
    LOCK_ATTEMPTS        = int(os.getenv('LOCK_ATTEMPTS',          5))
    LOCK_MINUTES         = int(os.getenv('LOCK_MINUTES',           15))
    CONFIRM_HOURS        = int(os.getenv('CONFIRM_HOURS',           2))
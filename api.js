// KisanYantra API Connector
const API_BASE = 'http://localhost:5000/api';

// ── Helper ─────────────────────────────────────────
async function apiCall(endpoint, method = 'GET', body = null) {
    const token = localStorage.getItem('ky_token') || sessionStorage.getItem('ky_token');
    const headers = { 'Content-Type': 'application/json' };
    if (token) headers['Authorization'] = `Bearer ${token}`;

    const opts = { method, headers };
    if (body) opts.body = JSON.stringify(body);

    try {
        const res = await fetch(`${API_BASE}${endpoint}`, opts);
        const data = await res.json();
        return { ok: res.ok, data };
    } catch (e) {
        console.error('API Error:', e);
        return { ok: false, data: { success: false, message: 'Network error' } };
    }
}

// ── Auth Module ────────────────────────────────────
const Auth = {
    login: (email, password, role) => apiCall('/auth/login', 'POST', { email, password, role }),
    register: (data) => apiCall('/auth/register', 'POST', data),
    sendOTP: (phone) => apiCall('/auth/send-otp', 'POST', { phone }),
    verifyOTP: (phone, otp) => apiCall('/auth/verify-otp', 'POST', { phone, otp }),
    logout: () => apiCall('/auth/logout', 'POST'),
    me: () => apiCall('/auth/me', 'GET'),
    getUser: () => {
        const u = localStorage.getItem('ky_user') || sessionStorage.getItem('ky_user');
        return u ? JSON.parse(u) : null;
    },
    saveUser: (user) => {
        localStorage.setItem('ky_user', JSON.stringify(user));
        sessionStorage.setItem('ky_user', JSON.stringify(user));
    },
    clear: () => {
        localStorage.removeItem('ky_user'); localStorage.removeItem('ky_token');
        sessionStorage.removeItem('ky_user'); sessionStorage.removeItem('ky_token');
    }
};

// ── Equipment ──────────────────────────────────────
const Equipment = {
    list: (params = {}) => {
        const q = new URLSearchParams(params).toString();
        return apiCall(`/equipment?${q}`, 'GET');
    },
    get: (id) => apiCall(`/equipment/${id}`, 'GET'),
    create: (data) => apiCall('/equipment', 'POST', data),
    categories: () => apiCall('/equipment/categories', 'GET'),
    nearby: (lat, lng, km = 20) => apiCall(`/location/nearby?lat=${lat}&lng=${lng}&km=${km}`, 'GET'),
};

// ── Bookings ───────────────────────────────────────
const Bookings = {
    create: (data) => apiCall('/bookings', 'POST', data),
    list: () => apiCall('/bookings', 'GET'),
    get: (id) => apiCall(`/bookings/${id}`, 'GET'),
    confirm: (id) => apiCall(`/bookings/${id}/confirm`, 'POST'),
    cancel: (id) => apiCall(`/bookings/${id}/cancel`, 'POST'),
};

// ── Tracking ───────────────────────────────────────
const Tracking = {
    get: (id) => apiCall(`/tracking/${id}`, 'GET'),
    dispatch: (id) => apiCall(`/tracking/${id}/dispatch`, 'POST'),
    complete: (id) => apiCall(`/tracking/${id}/complete`, 'POST'),
};

// ── Payment ────────────────────────────────────────
const Payment = {
    createOrder: (bookingId) => apiCall('/payment/create-order', 'POST', { booking_id: bookingId }),
    verify: (data) => apiCall('/payment/verify', 'POST', data),
    codConfirm: (bookingId) => apiCall('/payment/cod-confirm', 'POST', { booking_id: bookingId }),
    history: () => apiCall('/payment/history', 'GET'),
    getUPIQR: (bookingId) => apiCall(`/payment/upiqr/${bookingId}`, 'GET'),
    checkUPI: (bookingId) => apiCall('/payment/upicheck', 'POST', { booking_id: bookingId }),
};

// ── Location ───────────────────────────────────────
const Location = {
    save: (lat, lng) => apiCall('/location/save', 'POST', { lat, lng }),
    nearby: (lat, lng, km = 20) => apiCall(`/location/nearby?lat=${lat}&lng=${lng}&km=${km}`, 'GET'),
    districts: () => apiCall('/location/districts', 'GET'),
};

// ── Notifications ──────────────────────────────────
const Notifications = {
    list: () => apiCall('/notifications', 'GET'),
    readAll: () => apiCall('/notifications/read-all', 'POST'),
};

// ── Special Features ────────────────────────────────
const Special = {
    // Weather-based equipment suggestions
    weatherSuggestions: (lat, lng, district) => apiCall(`/special/weather-suggestions?lat=${lat}&lng=${lng}&district=${district}`, 'GET'),

    // Crop calendar
    cropCalendar: () => apiCall('/special/crop-calendar', 'GET'),

    // Government schemes
    governmentSchemes: () => apiCall('/special/government-schemes', 'GET'),

    // Mandi prices
    mandiPrices: (district) => apiCall(`/special/mandi-prices?district=${district || ''}`, 'GET'),

    // Village-level aggregation
    villageRequests: (category, district) => apiCall(`/special/village-requests?category=${category || ''}&district=${district || ''}`, 'GET'),

    // Group booking
    groupBooking: (equipmentId, startDate, endDate) => apiCall(`/special/group-booking?equipment_id=${equipmentId}&start_date=${startDate}&end_date=${endDate}`, 'GET'),

    // Insurance quote
    insuranceQuote: (equipmentId, days, value) => apiCall('/special/insurance-quote', 'POST', { equipment_id: equipmentId, days, equipment_value: value }),

    // Solar equipment
    solarEquipment: () => apiCall('/special/solar-equipment', 'GET'),

    // Route sharing
    routeShare: (destination, date) => apiCall(`/special/route-share?destination=${destination || ''}&date=${date || ''}`, 'GET'),
};

// ── Advanced Features ──────────────────────────────
const Features = {
    // Voice Advisory
    voiceAdvisory: (text, language) => apiCall('/features/voice-advisory', 'POST', { text, language }),

    // Farm Helpers
    findHelpers: (category, district, radius) => apiCall(`/features/farm-helpers?category=${category || 'all'}&district=${district || ''}&radius=${radius || 20}`, 'GET'),

    // Disease Scanner
    diseaseScan: (equipmentId) => apiCall('/features/disease-scan', 'POST', { equipment_id: equipmentId }),

    // Rental Calendar
    rentalCalendar: (equipmentId, month) => apiCall(`/features/rental-calendar?equipment_id=${equipmentId || ''}&month=${month || '2025-05'}`, 'GET'),

    // Organic Farming
    organicFarming: () => apiCall('/features/organic-farming', 'GET'),

    // Fuel Calculator
    fuelCalculator: (distance, dieselPrice, mileage, toll) => apiCall('/features/fuel-calculator', 'POST', { distance_km: distance, diesel_price: dieselPrice, mileage_kmpl: mileage, toll_charges: toll }),

    // Investment Calculator
    investmentCalculator: (equipPrice, yearlyDays, dailyRate) => apiCall('/features/investment-calculator', 'POST', { equipment_price: equipPrice, yearly_rental_days: yearlyDays, daily_rental_rate: dailyRate }),

    // Weather Alerts
    weatherAlerts: (district) => apiCall(`/features/weather-alerts?district=${district || 'Belgaum'}`, 'GET'),

    // Village Library
    villageLibrary: (village, taluk) => apiCall(`/features/village-library?village=${village || ''}&taluk=${taluk || ''}`, 'GET'),

    // Notification Settings
    getNotificationSettings: () => apiCall('/features/notification-settings', 'GET'),
    updateNotificationSettings: (settings) => apiCall('/features/notification-settings', 'POST', settings),
};

// ── Upload ─────────────────────────────────────────
const Upload = {
    equipmentImages: async (equipmentId, files) => {
        const token = localStorage.getItem('ky_token') || sessionStorage.getItem('ky_token');
        const form = new FormData();
        form.append('equipment_id', equipmentId);
        for (let f of files) form.append('images', f);
        const res = await fetch(`${API_BASE}/upload/equipment-images`, {
            method: 'POST',
            headers: { 'Authorization': `Bearer ${token}` },
            body: form
        });
        return { ok: res.ok, data: await res.json() };
    },
    profilePhoto: async (file) => {
        const token = localStorage.getItem('ky_token') || sessionStorage.getItem('ky_token');
        const form = new FormData();
        form.append('photo', file);
        const res = await fetch(`${API_BASE}/upload/profile-photo`, {
            method: 'POST',
            headers: { 'Authorization': `Bearer ${token}` },
            body: form
        });
        return { ok: res.ok, data: await res.json() };
    },
};

// ── Weather ─────────────────────────────────────────
const Weather = {
    get: (lat, lng) => apiCall(`/weather?lat=${lat}&lng=${lng}`, 'GET'),
};
# Timely Bite

A Zomato-inspired food delivery, dining reservations, healthy meals, 3D live order tracking, gift vouchers, wallet, and arcade mini-game Flutter application backed by FastAPI + SQLite/SQLAlchemy — with built-in **Static Demo Mode** so every feature works seamlessly with or without a live server.

## Highlights

- **Zomato-Style UI & Floating Navigation**:
  - Crimson-red (`#E23744`) & crisp white palette with **rounded-square cards, thumbnails, and cuisine tiles** (`BorderRadius 10–16`).
  - **Floating curved-corner bottom navigation bar** (`Delivery`, `Dining`, `Healthy`, `Account`) with the floating **CartBar** stacked above it.
  - Top header with **current location picker** on the left and **Wallet balance pill + Profile avatar** on the top-right, followed by a **Notice strip** and **Hero banner**.
- **Zomato-Style Login & Signup**:
  - Crimson hero collage header with **Skip**, `🇮🇳 +91` **Phone + OTP** verification flow, **Google / Demo** 1-tap login, and **Email/Password** sign-in & registration.
- **Location Permission & Delivery Confirmation**:
  - Tapping the location header lets you **Use current location**: prompts for device location permission, fetches the current street & city, and asks **"Is this your delivery location?"** before updating.
- **3D Google Map-Style Live Tracking**:
  - Perspective-tilted **3D map** with extruded buildings, parks, river, curved navigation route, animated pulsing delivery scooter beacon, **3D / 2D** toggle, delivery partner card, and real-time **WebSocket + HTTP polling** updates.
- **Rich Mock Data & Food Photography**:
  - **15 restaurants** and **58 menu items** across **Pune, Mumbai, Bengaluru, and Chennai** with curated food photography and offline gradient/emoji fallbacks, plus bundled Lottie animations (`assets/lottie/`).

## Database & Architecture

- **Database**: **SQLite** (`sqlite:///./timely_bite.db`) via **SQLAlchemy 2.0** ORM (`backend/app/database.py`, `backend/app/models.py`), with optional **PostgreSQL** support via `DATABASE_URL`.
- **Tables**: `users`, `restaurants`, `menu_items`, `orders`, `order_items`, `wallet_txns`, `reservations`, `vouchers`, `tickets`, and `game_scores` — auto-created and seeded on FastAPI startup.
- **Static Demo Mode**: If the backend server is unreachable (or toggled on in **Account → Static Demo Mode**), `Api` (`lib/core/api.dart`) seamlessly routes all requests to `MockBackend` (`lib/core/mock_backend.dart`).

## 1. Start the Backend (Optional — App Also Runs Statically)

```bash
cd backend
python -m venv .venv && source .venv/bin/activate     # Windows: .venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Interactive API docs: `http://localhost:8000/docs`

## 2. Run the Flutter App

```bash
flutter pub get
flutter run -d edge                # Web (Microsoft Edge)
# or: flutter run                  # Android emulator (connects to http://10.0.2.2:8000)
```

* **Real phone:** pass your machine's LAN IP: `flutter run --dart-define=API_URL=http://192.168.1.5:8000`, or tap **Server** on the sign-in screen.
* **Demo credentials:** tap **Skip / Demo**, use Phone + any 4-digit OTP, or sign in with `demo@timelybite.app` / `demo123`.

## Features & Demo Codes

| Feature | How it works |
|---|---|
| **Login & Signup** | Phone + OTP, 1-tap Demo/Skip, or Email + Password with JWT |
| **Location Flow** | Permission prompt → GPS location fetch → Delivery confirmation |
| **Discovery** | City switcher, search, `FAST` delivery toggle, rounded-square cuisine & restaurant cards |
| **Cart & Checkout** | Food thumbnails, Veg/Non-Veg badges, coupons (`WELCOME50`, `TIMELY20`), points (`100 pts = ₹10`), gift vouchers, Wallet or Cash on Delivery |
| **3D Live Tracking** | Interactive 3D/2D route map, animated courier beacon, WebSocket + polling updates, cancel while `placed` |
| **Dining** | Reserve a table (date, time, guests) at dine-in restaurants and manage/cancel bookings |
| **Healthy Mode** | Calorie slider, protein filters, vegetarian toggle, and quick goal presets |
| **Let Them Choose** | Send a meal voucher to another city; claim with `TB-GIFT500` in Static Mode |
| **Wallet & Rewards** | Balance, demo top-up (`+₹100`, `+₹500`, `+₹1000`), points, coupons, and transaction history |
| **Support** | Report an issue on delivered orders for instant rule-based wallet refunds |
| **Bite Arcade** | 15-second tap game with daily reward points and leaderboard |

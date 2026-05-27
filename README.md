# 📱 PresenceLink

> **Real-time child screen activity monitoring for parents** — Know when your children are using their phones, without being invasive.

Children spend a significant amount of time on their mobile devices, and parents often have no clear visibility into when they are actively using them. **PresenceLink** is a modern, privacy-conscious presence dashboard that lets parents see their children's real-time device activity, battery health, and screen usage patterns — all synced instantly across devices.

---

## ✨ Key Features

### 🔓 Real-Time Screen Status
- Detects screen **unlock**, **lock**, and **idle** events at the OS level using a headless background foreground service.
- Instantly syncs the child's activity state — **Active Now**, **Using Phone**, **Idle**, **Charging**, **Offline**, or **Signed Out**.

### 🔋 Live Battery Diagnostics
- Displays real-time **battery percentage** and **charging status** for each connected child.
- Configurable **sync intervals** (Realtime, 5 min, 15 min, 30 min) to balance freshness with battery efficiency.

### 📊 Activity History Logs
- Maintains a detailed timeline of screen usage patterns, battery state transitions, and unlock/lock events.
- Parents can review historical data to understand daily usage habits.

### 🔔 Check-In Nudges
- Send instant, gentle **one-tap check-in** notifications directly to a child's device.
- Powered by Supabase Postgres real-time insert listeners.

### 🕶️ Stealth Mode & Privacy Controls
- Children can toggle **Stealth Mode** to temporarily hide their activity — promoting trust and autonomy.
- Granular privacy toggles: hide online status, battery percentage, last seen, or activity state individually.
- Other devices see a distinct **deep purple "Stealth Mode"** indicator when privacy mode is active.

### 🔗 QR Code Connection System
- Connect parent and child devices by scanning a **unique QR code** — no phone numbers or emails needed.
- Manage connections with accept/reject request flows and one-swipe disconnection.

### 🎨 Premium UI/UX
- Sleek glassmorphic design with smooth micro-animations powered by `flutter_animate`.
- Full **Light / Dark / System** theme support with instant reactive switching.
- Shimmer loading skeletons, animated battery gauges, and presence halos for a polished experience.

---

## 🏗️ Architecture

PresenceLink follows a **feature-first clean architecture** pattern with clear separation of concerns:

```
lib/
├── core/
│   ├── constants/       # App colors, themes, design tokens
│   ├── models/          # Shared data models
│   ├── providers/       # Global providers (settings, etc.)
│   ├── services/        # Supabase, battery, notification, connectivity services
│   └── utils/           # Date formatting, helper utilities
├── features/
│   ├── auth/            # Authentication (login, register, forgot password)
│   ├── connections/     # QR scanning, connection requests, user search
│   ├── home/            # Main dashboard, presence cards, active users list
│   ├── notifications/   # In-app notification management
│   ├── onboarding/      # Splash screen, onboarding flow
│   ├── presence/        # User detail screen, activity timeline
│   └── profile/         # Profile editing, app settings, privacy settings
├── shared/
│   └── widgets/         # Reusable UI components (buttons, text fields, shimmer)
└── main.dart            # App entry point, background service initialization
```

### State Management
- **Riverpod** (`StateNotifierProvider`) for unidirectional, reactive state management across the entire app.
- **`appSettingsProvider`** — Global settings state backed by `SharedPreferences` for theme, alerts, and sync interval persistence.

### Background Service
- **`flutter_background_service`** runs a headless Dart isolate with its own Supabase connection.
- Monitors `SCREEN_ON`, `SCREEN_OFF`, and `SCREEN_UNLOCKED` events at the OS level.
- Continues tracking even when the app is minimized or the screen is locked.

### Real-Time Sync
- **Supabase Realtime Channels** subscribe to Postgres changes on `profiles`, `notifications`, and `connections` tables.
- Profile updates propagate instantly to all connected parent/child devices.

---

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| **Framework** | Flutter (Dart) |
| **State Management** | Riverpod 3.x |
| **Backend / Database** | Supabase (PostgreSQL + Realtime + Auth + RLS) |
| **Background Service** | `flutter_background_service` |
| **Screen Monitoring** | `screen_state` |
| **Battery** | `battery_plus` |
| **Notifications** | `flutter_local_notifications` |
| **QR Codes** | `qr_flutter` + `mobile_scanner` |
| **Animations** | `flutter_animate` |
| **Connectivity** | `connectivity_plus` |
| **Local Storage** | `shared_preferences` |

---

## 🚀 Getting Started

### Prerequisites

- **Flutter SDK** ≥ 3.3.0
- **Dart SDK** ≥ 3.3.0
- A **Supabase** project ([create one here](https://supabase.com))
- Android Studio / VS Code with Flutter extensions

### 1. Clone the Repository

```bash
git clone https://github.com/yourusername/PresenceLink.git
cd PresenceLink
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Configure Supabase

Create a `.env` file in the project root:

```env
SUPABASE_URL=https://your-project-id.supabase.co
SUPABASE_ANON_KEY=your-anon-key-here
```

### 4. Set Up the Database

1. Open your Supabase project's **SQL Editor**.
2. Copy the entire contents of [`supabase_schema.sql`](supabase_schema.sql) and execute it.
3. This creates all required tables, RLS policies, triggers, and functions.

### 5. Run the App

```bash
flutter run
```

> **⚠️ Important:** The background foreground service requires native Android permissions. After initial setup, do a **full rebuild** (stop and restart) rather than hot reload to properly link native code.

---

## 🗄️ Database Schema

PresenceLink uses **5 core tables** with Row-Level Security (RLS) enabled:

| Table | Purpose |
|---|---|
| `profiles` | User identity, real-time presence data, battery stats, and privacy toggles |
| `connection_requests` | Manages pending/accepted/rejected connection invitations |
| `connections` | Active parent-child connections (bidirectional) |
| `activity_logs` | Historical timeline of battery, charging, and screen state events |
| `notifications` | In-app push notification records (nudges, alerts) |

### Key Columns in `profiles`

```sql
-- Real-time Presence
is_online          boolean     -- Whether the device screen is active
activity_status    text        -- 'using_phone', 'idle', 'charging', 'offline', 'signed_out'
battery_percentage integer     -- Current battery level (0-100)
is_charging        boolean     -- Whether device is plugged in
last_seen          timestamptz -- Last activity timestamp

-- Privacy Controls
privacy_mode             boolean -- Full stealth mode toggle
hide_online_status       boolean -- Hide online/offline indicator
hide_battery_percentage  boolean -- Hide battery info
hide_last_seen           boolean -- Hide last seen timestamp
hide_activity_state      boolean -- Hide current activity
```

---

## 📱 App Screens

| Screen | Description |
|---|---|
| **Home Dashboard** | Real-time presence cards for all connected children with battery gauges and status indicators |
| **User Detail** | Detailed view with circular battery gauge, connectivity info, activity status, and nudge button |
| **Activity Timeline** | Historical log of screen usage patterns and battery events |
| **Connections** | Manage connections via QR code scanning, search, or pending requests |
| **Profile** | Edit personal info, share QR code, view connection stats |
| **App Settings** | Theme selection, in-app alerts toggle, battery sync interval configuration |
| **Privacy Settings** | Granular privacy toggles for online status, battery, last seen, and activity |

---

## 🔐 Privacy & Trust

PresenceLink is designed with a **trust-first philosophy**:

- **No GPS tracking** — Only monitors device screen state and battery, never location.
- **Consent-based connections** — Both parties must accept connection requests.
- **Child-controlled privacy** — Children can enable Stealth Mode or toggle individual privacy settings at any time.
- **Transparent indicators** — When Stealth Mode is active, parents see a clear "Stealth Mode" label instead of fake "Offline" data.
- **Row-Level Security** — All database queries are scoped by authenticated user ID via Supabase RLS policies.

---

## 🧪 Running Tests

```bash
flutter test
```

---

## 📄 License

This project is for educational and personal use. Feel free to fork and adapt for your own family's needs.

---

## 🤝 Contributing

Contributions, issues, and feature requests are welcome! Feel free to open an issue or submit a pull request.

---

<p align="center">
  Built with ❤️ using Flutter & Supabase
</p>

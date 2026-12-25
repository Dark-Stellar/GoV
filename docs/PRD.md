# Product Requirements Document: GoV

GoV — Vehicle Expense & Maintenance Tracker for Bangladesh (BDT default currency).

This PRD supersedes the earlier draft in this file and is linked from README.md and MEMORY.md.
User instruction: "create a prd md file that provides all the features of the whole app"

## 1. Project Overview
GoV is a cross-platform (Android/iOS) Flutter application for vehicle owners to manage vehicles, track expenses, scan receipts with on-device AI OCR, visualize spending, and access maps.

## 2. Target Audience
Vehicle owners (Bangladesh-first) who want to:
- Track fuel consumption, cost per liter, and total spending.
- Keep digital records of maintenance and other vehicle costs.
- Scan fuel receipts to auto-input amounts.
- Find nearby fuel stations on a live map.
- See spending trends in dynamic charts.

## 3. Core Features

### 3.1 Authentication & Accounts
- **Sign In (email + password)**: Supabase Auth; separate screen at `/signin`.
- **Registration (Sign Up)**: Separate screen at `/register` (sign-in and sign-up are distinct flows).
- **Google OAuth**: One-tap Google sign-in.
- **Email confirmation**: Auto-confirm enabled for development; graceful error if unconfirmed.
- **Admin Profile**: `public.profiles` table stores `role` ('admin' or 'user'). Settings screen shows a role badge. Admin credentials are provisioned via Supabase (create user with email + password, set `role = 'admin'` in profiles).
- **Sign Out**: Available in Settings with confirmation dialog.

### 3.2 Onboarding
- First-launch vehicle setup (type, nickname, plate number, fuel type, starting odometer).
- Completeness tracked via `settings` table key `onboarding_complete`.

### 3.3 Vehicle Management
- Multiple vehicles per user; archived/deleted via soft delete (`isDeleted`).
- Fields: type, nickname, plate number, fuel type, starting odometer.

### 3.4 Expense Tracking
- Categories: fuel, maintenance, other.
- Fields: amount, currency (BDT default), liters, price-per-liter, odometer, vendor, notes, receipt image.
- **AI Receipt Scanning (OCR)**: On-device Google ML Kit text recognition. User picks/photographs a receipt; parser extracts amount, vendor, liters, and price-per-liter and auto-fills the form. Extraction confidence (high/medium/low) is stored; record flagged `aiExtracted`.

### 3.5 Dashboard & Visualization
- KPI cards: total fuel expense, maintenance expense, average fuel economy, total distance.
- **Dynamic charts (fl_chart)**:
  - Pie chart of current-month expenses by category.
  - Bar chart of last 6 months' spending.
- Vehicle filter selector.

### 3.6 Map
- OpenStreetMap tiles via flutter_map (no API key).
- Device location via geolocator (fine + coarse permissions in AndroidManifest).
- Nearby fuel station browsing.

### 3.7 Settings
- User profile card with avatar, email, and role badge (admin/user).
- Currency (BDT ৳ default; Tk, $, €, ₹ supported).
- Notifications toggle (maintenance & expense reminders).
- App version, sign out.

### 3.8 Offline-First Data
- All data stored locally in Drift (SQLite): `vehicles`, `expenses`, `settings`, `sync_queue`.
- Changes queued in `sync_queue` for later sync to Supabase.

## 4. Non-Functional Requirements
- **Offline-capable**: Expense logging and dashboards work without network (map tiles need internet).
- **Privacy**: Receipt OCR runs entirely on-device; no images uploaded.
- **Security**: Only Supabase anon key in client; `service_role` key never embedded. RLS expected on Supabase tables.

## 5. Technical Stack
| Layer | Technology |
|---|---|
| UI | Flutter (Material 3, teal theme) |
| State | Riverpod |
| Routing | GoRouter |
| Auth | Supabase Auth (email/password + Google OAuth) |
| Local DB | Drift (SQLite) |
| Charts | fl_chart 0.69 |
| Map | flutter_map + OpenStreetMap |
| Location | geolocator |
| OCR | Google ML Kit text recognition |

## 6. Navigation Layout
Bottom navigation bar: **Map (left) · Dashboard (center, default) · Settings (right)**.

## 7. Future Roadmap
- Google OAuth production config (SHA-1, consent screen).
- Cloud sync of `sync_queue` to Supabase.
- Real-time fuel price data in station finder.
- Export reports (PDF/CSV).

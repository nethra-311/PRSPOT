# ParkSpot — Privacy & Security Review

This document summarizes the privacy and security posture of the **ParkSpot** offline-first Flutter prototype (`Source-Code/`).

## 1. Local Data Handling & Storage
- All app data is stored locally on the device via `SharedPreferences` (`StorageService`):
  - `parkspot_users_v1`: local demo user accounts.
  - `parkspot_current_user_id_v1`: active session user ID.
  - `parkspot_locations_v2`: parking facilities, coordinates, rates, categories, and slot states.
  - `parkspot_bookings_v1`: reservation records (reference code, vehicle number, slot, time window, status).
- No data is transmitted to any custom backend, analytics SDK, or third-party tracker.
- The **only** outbound network request made by the Flutter app is fetching map tiles over HTTPS from OpenStreetMap: `https://tile.openstreetmap.org/{z}/{x}/{y}.png`.
- No API keys, tokens, or cloud credentials are present in `Source-Code/`.

## 2. Input Validation
- **Login & Registration (`LoginScreen`, `AuthProvider`):** validates non-empty fields, minimum mobile number length, minimum password length (4 chars for demo registration), and unique username/mobile number.
- **Booking (`BookingScreen`, `BookingConfirmationScreen`, `ParkingProvider`):** requires an available slot (blocks `occupied` and `maintenance`), validates vehicle number, enforces review/confirmation before saving, and rejects overlapping active bookings on the same slot and time period.
- **Admin Location & Slot Management (`AdminScreen`, `ParkingProvider`):** validates location name, address, latitude (`-90` to `90`), longitude (`-180` to `180`), positive hourly rate, capacity (`1` to `200`), non-empty/unique slot labels, and prevents deleting the final slot of a location.
- **Backup / Restore (`ParkingRepository`):** parses JSON safely with schema validation (`schemaVersion: 1`) and skips corrupted entries during startup loads.

## 3. Destructive Operations
- **Logout (`DashboardScreen`):** requires confirmation dialog before clearing the session.
- **Cancel Booking (`BookingHistoryScreen`):** requires confirmation dialog before cancelling and freeing the slot.
- **Delete Parking Location (`AdminScreen`):** requires confirmation dialog, warns when associated bookings exist, and preserves historical booking records safely.
- **Remove Slot (`AdminScreen`):** prevents removing the last slot of a facility.

## 4. Permissions (Least Privilege)
Because `android/` has not been generated yet on this machine (run `flutter create . --platforms=android,web` once Flutter is installed), only the following Android permission is required by actual features:
- `android.permission.INTERNET` — required to load OpenStreetMap tiles via `flutter_map`.

Do **not** request unnecessary permissions such as `ACCESS_FINE_LOCATION`, `CAMERA`, `READ_CONTACTS`, `RECORD_AUDIO`, or external storage permissions unless those features are explicitly implemented in a future release.

## 5. Known Limitations of the Offline Prototype
1. **Plain-text demo passwords:** `AuthRepository` stores pre-seeded and locally registered passwords in plain text inside `SharedPreferences` strictly for offline academic demonstration. Production builds must move authentication to a backend using salted slow hashing (e.g., Argon2/bcrypt) or an identity provider (OAuth2/OIDC/Firebase Auth), and store session tokens in `flutter_secure_storage` / Android Keystore.
2. **Client-side role enforcement:** `isAdmin` is checked purely in local client state. In a production app, admin authorization must be enforced server-side.
3. **Demo data & simulated availability:** Parking facilities and slot statuses are manually simulated locally rather than fed by real IoT sensors.
4. **Repository template note:** The outer repository template includes an unused Windows source file at `setup/keylogger/Windows/` inherited from the starter template. ParkSpot itself (`Source-Code/`) contains **no** keyloggers, spyware, or monitoring code. Do not bundle or run `setup/keylogger/` with the ParkSpot application.
5. **Release signing:** Before publishing to Google Play, configure a dedicated release keystore and keep keystore files and `android/local.properties` out of Git.

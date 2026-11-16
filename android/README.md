# Tikita Android

Native Java guest app for Android 9+. The organizer portal is the web app. The Android app uses the shared [API contract](../docs/API-v1.md) for events, authentication, favorites, demo bookings, and tickets. QR codes encode the server-issued `ticketCode`; directions open an installed map app. The optional listening profile is a local UI demo.

The app is layered: `MainActivity` renders guest screens, `GuestViewModel` holds screen state and actions, `ApiClient` calls `/api/v1`, and `SessionStore` persists only auth/session data. City, category, query, and listening demo preferences are stored locally. Events, favorites, and bookings are fetched from the server and held only in memory.

Build with JDK 17, Android SDK Platform 36 and Build-Tools 36.0.0:

```powershell
.\gradlew.bat :app:assembleDebug :app:testDebugUnitTest
```

The debug build targets `http://10.0.2.2:8080` for the Android emulator. Override the API origin with `-PtikitaApiBaseUrl=https://your-api.example` or `TIKITA_API_BASE_URL`; the client appends `/api/v1`. Release builds default to an invalid HTTPS address and require a real API origin. Install `app/build/outputs/apk/debug/app-debug.apk` on Android 9+.

Checkout is a demo reservation. No card is charged; no SMS or Spotify account data is exchanged. Organizer check-in and ticket validity depend on the server.

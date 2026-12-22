# Kickdog for iOS

Native SwiftUI client for [Kickdog](https://github.com/Cskybun/kickdog). It signs in with the same accounts as the web app and reads and writes the same Rust API.

## Open

```bash
xcodegen generate
open Kickdog.xcodeproj
```

Xcode 16 or newer. Deployment target iOS 17.

## Backend

The live web app is [https://kickdog.92-242-188-203.sslip.io/](https://kickdog.92-242-188-203.sslip.io/). Native clients use that same origin: after the matching Kickdog web change is deployed, `GET /health` and `/api/*` are proxied to the Rust API. Sign in with the same email and password as the web app. The session token is stored in the Keychain and sent as `Authorization: Bearer`.

Default API origin:

```
https://kickdog.92-242-188-203.sslip.io
```

You can change the API URL on the sign-in screen or in Settings. For a local stack, use the web origin that proxies the API (for example `http://127.0.0.1:5173`) or the API itself at `http://127.0.0.1:8080`.

The API process stays on the compose network. `scripts/publish-api-domain.sh` can attach a dedicated Dokploy domain when `DOKPLOY_API_KEY` is set; it reads the key from the environment and never writes it to disk.

## Screens

Home, Planner, Todos, Habits, Notes, Goals, Wiki, Bundles, Modules, Tables, and Settings.

## Tests

```bash
xcodebuild test -scheme Kickdog -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

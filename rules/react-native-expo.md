---
paths:
  - "**/app.json"
  - "**/app.config.*"
  - "**/eas.json"
  - "**/metro.config.*"
  - "**/app/**/*.{ts,tsx}"
  - "**/src/**/*.{ts,tsx}"
---

# React Native + Expo (mobile)
Applies only when package.json has `expo`. React shared and JS/TS rules also apply; follow the installed Expo SDK docs.
- Packages: `npx expo install` for SDK-compatible versions; `npx expo-doctor` after dependency changes. No bare native edits unless the project uses prebuild or a config plugin needs it.
- Routing: Expo Router files in `app/` (or `src/app`) stay thin; logic in `src/features`. `_layout.tsx` per stack or tabs; protect private groups with one layout redirect; typed routes when enabled; deep links via the app scheme.
- Auth: tokens only in `expo-secure-store`, never AsyncStorage; `privateApi` reads them from there. OAuth via `expo-auth-session` with PKCE. No secrets in the app: `EXPO_PUBLIC_*` ship inside the bundle.
- Lists: FlatList or FlashList with stable `keyExtractor`, memoized items, `getItemLayout` or fixed sizes when known; no long lists in ScrollView.
- Images: `expo-image` with caching and proper sizes.
- Startup and memory: keep the splash screen until fonts and session load, lazy-load heavy screens, unsubscribe listeners, avoid large in-memory arrays. Animations with Reanimated off the JS thread.
- UI: `StyleSheet` or the repo's system with tokens in `src/theme` (spacing 4/8/12/16/24, radius 2–4, light/dark). Safe areas, `useWindowDimensions` for responsive layouts, touch targets ≥44pt, `accessibilityLabel`/`accessibilityRole`. Khmer text sets `fontFamily` to Kantumruy Pro via `expo-font` (React Native has no font fallback).
- Errors: route `ErrorBoundary` export; offline and retry handled in the query layer.
- Tests: jest-expo + React Native Testing Library. `npx jest <file>`, then `npx tsc --noEmit` and lint.

# React Native reference (read the installed version)

> **Framework**: React Native, React, TypeScript. Read `react-native` in `package.json`. Newest on 2026-12-28: 0.89.1. Expo project: read `references/expo.md` too.
> **Official docs**: https://reactnative.dev/docs/getting-started
> **Check a component before you use it**: `https://reactnative.dev/docs/<version>/<component>` shows that version's page, with its deprecation notice.

## What moved

- **0.82 and later: only the New Architecture**; `newArchEnabled=false` is ignored. New native modules are Turbo Modules with a spec.
- `SafeAreaView` from `react-native` is deprecated: `react-native-safe-area-context`.
- `InteractionManager` defers nothing from 0.80 and is gone in 0.87: `requestIdleCallback`.
- **0.87** also needs the Android Gradle plugin 9 and Node 22.13, removes `StatusBar` colours and `translucent`, moves the Jest preset to its own package, and makes the Strict TypeScript API the default (deep imports stop type-checking).
- **0.89** removes `TextInput`'s `blurOnSubmit` (use `submitBehavior`) and `react-native/assets-registry`; libraries that ship generated JNI code must generate it again ([changelog](https://github.com/react/react-native/blob/main/CHANGELOG.md)).
- Hermes is the engine; check that the release build uses it. Flipper is gone: React DevTools and the Hermes profiler.
- React Compiler on: hand-written `useMemo` and `memo` need a reason.
- `react-native-fast-image` has had no release since 2022: `expo-image`.

## Choices and rules

The project's own structure and libraries win. With none: `src/features/<name>/{screens,components,hooks,services,store}`, React Navigation 7 typed, TanStack Query behind one client, `react-native-keychain` or `expo-secure-store` for tokens, MMKV for choices, SQLite for records. Never AsyncStorage for a secret.

- **The client has a timeout**: `fetch` and axios never end by themselves on Android.
- `useState` and stores die with the process: typed text is stored as a draft.
- A number, date or JSON from a link, a push or storage is checked before use.
- **Biometrics:** `expo-local-authentication` only answers yes or no. `react-native-keychain` with an access-control constant protects the token itself; which constant decides what a new finger does (`ai/patterns/native-storage.md`).

```ts
export async function request<T>(path: string, schema: z.ZodType<T>, init: RequestInit = {}) {
  const res = await fetch(API_URL + path, { ...init, signal: AbortSignal.timeout(TIMEOUT_MS) });   // older versions: an AbortController and a timer
  if (!res.ok) throw new ApiError(res.status, path);
  return schema.parse(await res.json());
}
```

## Accessibility

- A touchable with only an icon: `accessibilityRole="button"` and `accessibilityLabel`. Selected, checked, disabled, expanded: `accessibilityState`.
- 44 pt on iOS, 48 dp on Android with `minWidth` and `minHeight`; `hitSlop` does not change the size a checker reads.
- `accessible` on a container joins its children: never over something pressed. A swipe also has `accessibilityActions`. A message: `AccessibilityInfo.announceForAccessibility` or `accessibilityLiveRegion`.

## Render-discipline fingerprints

| # | Detector | In React Native |
|---|---|---|
| 1 | oversized-state-scope | `useState` on the screen, passed far down; a context value built on each render |
| 2 | side-effect-in-build | a request or `setState` while rendering |
| 3 | missing-stable-subtree | a hot, pure child with no `memo` (compiler off) |
| 4 | unstable-list-item-props | inline `renderItem` and style objects in a list |
| 5 | unvirtualized-list | `ScrollView` with `.map()` over data that grows |
| 6 | animation-rebuilds-subtree | a value changed by JS on each frame |
| 7 | store-overinvalidation | the whole store or context read for one field |
| 8 | logic-in-view | parsing, error mapping or rules in the component |

Lint: `eslint-plugin-react-hooks`, `eslint-plugin-react-perf`. Evidence: React DevTools Profiler commits, before and after.

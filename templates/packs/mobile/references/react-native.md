# React Native reference (read the installed version)

> **Framework**: React Native, React, TypeScript. Read `react-native` in `package.json`. Newest on 2026-08-11: 0.87.0. Expo project: read `references/expo.md` too.
> **Official docs**: https://reactnative.dev/docs/getting-started
> **Check a component before you use it**: `https://reactnative.dev/docs/<version>/<component>` shows that version's page, with its deprecation notice.

## What moved

- **0.82 and later: only the New Architecture**; `newArchEnabled=false` is ignored. New native modules are Turbo Modules with a spec.
- `SafeAreaView` from `react-native` is deprecated: `react-native-safe-area-context`.
- `InteractionManager` defers nothing from 0.80 and is gone in 0.87.
- Hermes is the engine; check that the release build uses it. Flipper is gone: React DevTools and the Hermes profiler.
- React Compiler on: hand-written `useMemo` and `memo` need a reason.
- `react-native-fast-image` has had no release since 2022: `expo-image`.

## Structure and choices

`src/features/<name>/{screens,components,hooks,services,store}`, `src/shared/`, `src/navigation/`. Follow the project's own if it differs.

- **Routes:** React Navigation 7 or later, typed. **State:** Zustand or Redux Toolkit. **Server data:** TanStack Query behind one client. **Forms:** React Hook Form with Zod.
- **Storage:** MMKV for choices, `react-native-keychain` or `expo-secure-store` for tokens, SQLite for records. Never AsyncStorage for a secret.
- **Lists:** `FlatList` or FlashList for data that grows. No published number says when: measure.
- **Animation:** Reanimated and Gesture Handler, off the JS thread.

## Rules

- No `fetch` in a component. **The client has a timeout**: `fetch` and axios never end by themselves on Android.
- Work in an effect is undone in its cleanup: listeners, timers, `AppState`, subscriptions.
- `useState` and stores die with the process: typed text is stored as a draft.
- A number, date or JSON from a link, a push or storage is checked before use.
- Pictures have a size. Both platforms are tested for every feature.

```ts
export async function request<T>(path: string, schema: z.ZodType<T>, init: RequestInit = {}) {
  const res = await fetch(API_URL + path, { ...init, signal: AbortSignal.timeout(TIMEOUT_MS) });
  if (!res.ok) throw new ApiError(res.status, path);
  return schema.parse(await res.json());
}
```

(`AbortSignal.timeout` needs a recent version; otherwise an `AbortController` and a timer.)

## Accessibility

- A touchable with only an icon: `accessibilityRole="button"` and `accessibilityLabel`. With a `Text` child it has a name. Selected, checked, disabled, expanded: `accessibilityState`.
- 44 pt on iOS, 48 dp on Android with `minWidth` and `minHeight`; `hitSlop` does not change the size a checker reads.
- Never `allowFontScaling={false}` on text people read.
- `accessible` on a container joins its children: never over something pressed. A swipe also has `accessibilityActions`. A message: `AccessibilityInfo.announceForAccessibility` or `accessibilityLiveRegion`.
- Check: `screen.getByRole('button', { name: 'Add to cart' })` in React Native Testing Library.

**Biometrics:** `expo-local-authentication` only answers yes or no. `react-native-keychain` with an access-control constant protects the token itself; which constant decides what a new finger does (`ai/patterns/native-storage.md`).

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

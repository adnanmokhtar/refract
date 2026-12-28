# Tracker SDKs: what they do by themselves

| Stack | Hooks | Release and environment |
|---|---|---|
| Node (`@sentry/node`, `nestjs`, `nextjs`) | uncaught exception and unhandled rejection: on by default. Without a tracker, Node ends the process and writes text to stderr | `SENTRY_RELEASE`, `SENTRY_ENVIRONMENT` from the environment |
| Browser | `onerror`, `onunhandledrejection`: on | nothing at run time: a build `define` or the plugin's `release.inject` |
| Python (`sentry-sdk`) | `sys.excepthook`: on; check threads and asyncio at the installed version | environment defaults to `production` |
| Go (`sentry-go`) | none: any panic in a goroutine ends the process | `ClientOptions` or `SENTRY_RELEASE` |
| JVM | uncaught handler; an executor task keeps its exception in the `Future` | `sentry.release`, `sentry.environment` |
| .NET | AppDomain; `UnobservedTaskException` fires only at finalization | options or environment |
| Mobile | the SDK's crash handler | usually from the app version: check |

Vite: `sourcemap: 'hidden'` and the plugin with `filesToDeleteAfterUpload`. By hand: `sentry-cli sourcemaps inject dist`, then `sentry-cli sourcemaps upload --release "$RELEASE" dist`. `sourcemaps explain` was removed in sentry-cli 3.

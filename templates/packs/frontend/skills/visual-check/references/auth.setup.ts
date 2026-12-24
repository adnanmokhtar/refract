import { test as setup, expect } from "@playwright/test";
import fs from "node:fs";
// Load .env into process.env — dependency-free. Playwright runs in Node, which does NOT
// auto-load .env the way Vite does, so without this the creds are undefined even though
// they are IN .env. Prefer `import "dotenv/config"` if the project already has dotenv.
try {
  for (const line of fs.readFileSync(".env", "utf8").split("\n")) {
    const m = line.match(/^\s*([\w.]+)\s*=\s*(.*?)\s*$/);
    if (m && process.env[m[1]] === undefined) process.env[m[1]] = m[2].replace(/^(['"])(.*)\1$/, "$2");
  }
} catch { /* no .env file — rely on ambient env */ }
const authFile = "tests/.auth/user.json";
setup("authenticate", async ({ page }) => {
  const email = process.env.E2E_EMAIL, password = process.env.E2E_PASSWORD;
  if (!email || !password) throw new Error("Set E2E_EMAIL/E2E_PASSWORD in .env first.");
  await page.goto("/login");                          // ← detected login route
  await page.fill("#email", email);                   // ← detected email selector
  await page.fill("input[type=password]", password);  // ← detected password selector
  await page.click('button[type="submit"]');          // ← detected submit selector
  await page.waitForURL((u) => !u.pathname.includes("/login"), { timeout: 30_000 });
  // Prove a session landed, whichever store the app uses: a cookie (most server-session and
  // BFF apps, often httpOnly) or a localStorage token.
  const state = await page.context().storageState();
  const session = /sess|auth|token|sid|jwt/i;
  const ok = state.cookies.some((c) => session.test(c.name))
    || state.origins.some((o) => o.localStorage.some((e) => session.test(e.name)));
  expect(ok, "no session cookie or token after login — check creds/selectors").toBeTruthy();
  // ← detected surface marker: the strongest proof, and the only one for IndexedDB-held sessions
  // await expect(page.getByRole("heading", { name: /dashboard/i })).toBeVisible();
  fs.mkdirSync("tests/.auth", { recursive: true });
  // indexedDB: true (Playwright ≥ 1.51) also saves IndexedDB, where Firebase Auth keeps its tokens
  await page.context().storageState({ path: authFile, indexedDB: true });
});

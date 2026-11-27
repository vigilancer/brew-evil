# Full worked example (Playwright) — skill template

This is a **complete, copy-paste template** that exercises every section of a
`SKILL.md`. Use it as a starting point when building a new skill.

```yaml
---
name: playwright-e2e
description: >
  Write and run end-to-end browser tests with Playwright. Use when the user
  asks to automate a browser flow, write an e2e test, test login or a form
  submission, or simulate clicks and navigation in a web app. Also triggers
  on: "e2e test", "end to end test", "playwright", "automate browser", "smoke test".
allowed-tools: Bash Read Write Edit
---

## When to use this skill
When the user wants an automated, real-browser test of a web app rather than
a unit test of a function.

## Setup

Run once:

```bash
npx playwright install
```

## Test workflow

1. Read the app's routes from `references/routes.md` to pick meaningful flows.
2. Create tests under `tests/`, one per user flow (see `references/fixture.ts`).
3. Run a single test to confirm it passes:

   ```bash
   npx playwright test tests/login.spec.ts
   ```

4. Run the full suite:

   ```bash
   npx playwright test
   ```

5. If a test fails: reproduce with `--headed` and `--debug`, capture a
   screenshot/trace, fix the assertion or the app, then re-run.

## Writing robust locators

- Prefer role/text/label locators: `getByRole('button', { name: 'Save' })`.
- Avoid brittle CSS/XPath that changes with layout.
- Never rely on `waitForTimeout` for correctness; use `expect(...).toBeVisible()`.

## Gotchas

- In CI tests may run headless — set `PLAYWRIGHT_HEADLESS=1` if you need it.
- The base URL comes from `--base-url`; it is not hardcoded in fixtures.
- Network-only mocks break real interaction tests — use them only for
  deterministic back-end responses.

## Output

After running, report: pass/fail counts, the list of failing tests with the
shortest failing assertion, and any trace/screenshot paths under `test-results/`.
```

## Template note

The files referenced inside this template (`references/fixture.ts`,
`references/routes.md`, `tests/login.spec.ts`) are **illustrative, not shipped**.
They exist to show where such files would go; copy or create them as needed for
your actual skill instead of assuming they are present.

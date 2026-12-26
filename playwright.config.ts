import { defineConfig, devices } from '@playwright/test';
import 'dotenv/config';

const isCI = !!process.env.CI;

// Web and end-to-end tests: the public practice shop by default, your app later.
const WEB_URL = process.env.BASE_URL ?? 'https://www.saucedemo.com';
// API tests: the sample Go service in this repo by default, your API later.
const API_URL = process.env.API_BASE_URL ?? 'http://localhost:8080';
const usingLocalApi = API_URL.startsWith('http://localhost');

// Every run writes to its own files, named after the suite (PW_SUITE, set by the Makefile), so running one
// suite never erases another suite's report, JUnit file, traces or screenshots.
const SUITE = (process.env.PW_SUITE ?? 'adhoc').replace(/[^a-z0-9-]/gi, '-');

export default defineConfig({
  fullyParallel: true,
  forbidOnly: isCI,               // a forgotten test.only fails CI instead of silently skipping tests
  retries: isCI ? 2 : 0,           // a test that passes on retry is reported as "flaky"
  workers: isCI ? 4 : undefined,
  timeout: 30_000,
  expect: { timeout: 5_000, toHaveScreenshot: { maxDiffPixelRatio: 0.01 } },
  outputDir: `reports/playwright-artifacts/${SUITE}`,
  reporter: [
    ['list'],
    ['html', { outputFolder: `reports/playwright/${SUITE}`, open: 'never' }],
    ['junit', { outputFile: `reports/junit/playwright-${SUITE}.xml` }],
    // JUnit records a test that passed only on a retry as a plain pass; the JSON report keeps "flaky",
    // and scripts/test_summary.py reads it so flaky tests get their own column.
    ['json', { outputFile: `reports/json/playwright-${SUITE}.json` }],
  ],
  use: {
    trace: 'retain-on-failure',
    screenshot: 'only-on-failure',
    video: 'retain-on-failure',
    testIdAttribute: 'data-test', // the demo shop uses data-test; most apps use data-testid
  },

  // Starts the sample Go API automatically for API tests (skipped if you point API_BASE_URL elsewhere).
  webServer: usingLocalApi
    ? {
        command: 'go run .',
        cwd: 'services/go-tasks',
        url: `${API_URL}/health`,
        reuseExistingServer: !isCI,
        timeout: 120_000,
      }
    : undefined,

  projects: [
    // ---- API tests (black-box, over HTTP) ----
    { name: 'api', testDir: './tests/api', use: { baseURL: API_URL } },

    // ---- Web tests (page-level checks in every browser) ----
    { name: 'web-chromium', testDir: './tests/web', use: { ...devices['Desktop Chrome'], baseURL: WEB_URL } },
    { name: 'web-firefox', testDir: './tests/web', use: { ...devices['Desktop Firefox'], baseURL: WEB_URL } },
    { name: 'web-webkit', testDir: './tests/web', use: { ...devices['Desktop Safari'], baseURL: WEB_URL } },
    { name: 'web-mobile-safari', testDir: './tests/web', use: { ...devices['iPhone 15'], baseURL: WEB_URL } },
    { name: 'web-mobile-chrome', testDir: './tests/web', use: { ...devices['Pixel 7'], baseURL: WEB_URL } },

    // ---- Functional end-to-end tests (full user journeys) ----
    { name: 'e2e', testDir: './tests/e2e', use: { ...devices['Desktop Chrome'], baseURL: WEB_URL } },
  ],
});

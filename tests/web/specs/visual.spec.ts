// WEB TESTS: visual regression. Compares screenshots with approved "baseline" images.
// First run: creates baselines in visual.spec.ts-snapshots/. Review them, then commit them.
// After an intended design change: make test-visual-update
// Baselines are per browser and per operating system (macOS and Linux render text slightly differently).
import { test, expect } from '../fixtures';

test.describe('Visual regression', () => {
  test('login page @visual', async ({ page, loginPage }) => {
    await loginPage.goto();
    await expect(page).toHaveScreenshot('login.png', { fullPage: true });
  });

  test('product list @visual', async ({ page, loggedIn }) => {
    await expect(page).toHaveScreenshot('inventory.png', { fullPage: true });
  });
});

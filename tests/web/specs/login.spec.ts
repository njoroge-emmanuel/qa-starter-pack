// WEB TESTS: page-level checks of one screen, run in 5 browser profiles.
// Run: make test-web   (smoke only: make test-web-smoke)
import { test, expect, USER, PASSWORD } from '../fixtures';

test.describe('Login page', () => {
  test.beforeEach(async ({ loginPage }) => {
    await loginPage.goto();
  });

  test('valid user reaches the product list @smoke', async ({ loginPage, inventoryPage }) => {
    await loginPage.login(USER, PASSWORD);
    await expect(inventoryPage.items.first()).toBeVisible();
  });

  test('wrong password shows a clear error', async ({ loginPage }) => {
    await loginPage.login(USER, 'wrong-password');
    await expect(loginPage.error).toContainText('do not match');
  });

  test('empty form asks for a username', async ({ loginPage }) => {
    await loginPage.loginButton.click();
    await expect(loginPage.error).toContainText('Username is required');
  });

  test('missing password is reported', async ({ loginPage }) => {
    await loginPage.username.fill(USER);
    await loginPage.loginButton.click();
    await expect(loginPage.error).toContainText('Password is required');
  });

  test('locked-out user is blocked', async ({ loginPage }) => {
    await loginPage.login('locked_out_user', PASSWORD);
    await expect(loginPage.error).toContainText('locked out');
  });

  test('password field hides what is typed', async ({ loginPage }) => {
    await expect(loginPage.password).toHaveAttribute('type', 'password');
  });

  test('signed-out user cannot open a protected page', async ({ page, loginPage }) => {
    await page.goto('/inventory.html');
    await expect(loginPage.error).toContainText('only access');
  });
});

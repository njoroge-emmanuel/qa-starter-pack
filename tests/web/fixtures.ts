import { test as base, expect } from '@playwright/test';
import { LoginPage } from './pages/LoginPage';
import { InventoryPage } from './pages/InventoryPage';
import { CheckoutPage } from './pages/CheckoutPage';

export const USER = process.env.TEST_USER ?? 'standard_user';
export const PASSWORD = process.env.TEST_PASSWORD ?? 'secret_sauce';

type Pages = {
  loginPage: LoginPage;
  inventoryPage: InventoryPage;
  checkoutPage: CheckoutPage;
  loggedIn: InventoryPage; // starts the test already logged in
};

export const test = base.extend<Pages>({
  loginPage: async ({ page }, use) => use(new LoginPage(page)),
  inventoryPage: async ({ page }, use) => use(new InventoryPage(page)),
  checkoutPage: async ({ page }, use) => use(new CheckoutPage(page)),
  loggedIn: async ({ page }, use) => {
    const login = new LoginPage(page);
    await login.goto();
    await login.login(USER, PASSWORD);
    const inventory = new InventoryPage(page);
    await expect(inventory.items.first()).toBeVisible();
    await use(inventory);
  },
});

export { expect };

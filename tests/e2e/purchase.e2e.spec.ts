// FUNCTIONAL END-TO-END TESTS: complete business journeys, from the user's point of view,
// across several pages. Fewer than web tests, but each one proves a whole flow works.
// Run: make test-e2e
import { test, expect, USER, PASSWORD } from '../web/fixtures';

test.describe('Purchase journey', () => {
  test('a customer logs in, buys a product and logs out @smoke', async ({ page, loginPage, inventoryPage, checkoutPage }) => {
    await test.step('Log in', async () => {
      await loginPage.goto();
      await loginPage.login(USER, PASSWORD);
      await expect(inventoryPage.items.first()).toBeVisible();
    });

    await test.step('Add a product to the cart', async () => {
      await inventoryPage.addToCart('sauce-labs-backpack');
      await expect(inventoryPage.cartBadge).toHaveText('1');
    });

    await test.step('Review the cart', async () => {
      await inventoryPage.openCart();
      await expect(page.getByText('Sauce Labs Backpack')).toBeVisible();
    });

    await test.step('Enter delivery details', async () => {
      await checkoutPage.checkoutButton.click();
      await checkoutPage.fillDetails('Emmanuel', 'Tester', '00100');
    });

    await test.step('Check the order summary', async () => {
      await expect(page.getByText(/Item total: \$29\.99/)).toBeVisible();
    });

    await test.step('Place the order', async () => {
      await checkoutPage.finishButton.click();
      await expect(checkoutPage.completeHeader).toContainText('Thank you');
    });

    await test.step('Log out', async () => {
      await page.getByRole('button', { name: 'Open Menu' }).click();
      await page.getByTestId('logout-sidebar-link').click();
      await expect(loginPage.loginButton).toBeVisible();
    });
  });

  test('checkout cannot continue without required details', async ({ page, loggedIn, checkoutPage }) => {
    await loggedIn.addToCart('sauce-labs-backpack');
    await loggedIn.openCart();
    await checkoutPage.checkoutButton.click();

    await checkoutPage.fillDetails('', 'Tester', '00100');
    await expect(checkoutPage.error).toContainText('First Name is required');

    await checkoutPage.fillDetails('Emmanuel', 'Tester', '');
    await expect(checkoutPage.error).toContainText('Postal Code is required');
    await expect(page).toHaveURL(/checkout-step-one/);
  });
});

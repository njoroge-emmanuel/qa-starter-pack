// WEB TESTS: product list behaviour.
import { test, expect } from '../fixtures';

test.describe('Product list', () => {
  test('shows products @smoke', async ({ loggedIn }) => {
    await expect(loggedIn.items).not.toHaveCount(0);
  });

  test('sorts by price, low to high', async ({ loggedIn }) => {
    await loggedIn.sortSelect.selectOption('lohi');
    const prices = await loggedIn.prices();
    expect(prices).toEqual([...prices].sort((a, b) => a - b));
  });

  test('sorts by price, high to low', async ({ loggedIn }) => {
    await loggedIn.sortSelect.selectOption('hilo');
    const prices = await loggedIn.prices();
    expect(prices).toEqual([...prices].sort((a, b) => b - a));
  });

  test('cart badge counts added items and clears when removed', async ({ page, loggedIn }) => {
    await loggedIn.addToCart('sauce-labs-backpack');
    await loggedIn.addToCart('sauce-labs-bike-light');
    await expect(loggedIn.cartBadge).toHaveText('2');

    await page.getByTestId('remove-sauce-labs-backpack').click();
    await page.getByTestId('remove-sauce-labs-bike-light').click();
    await expect(loggedIn.cartBadge).toHaveCount(0);
  });
});

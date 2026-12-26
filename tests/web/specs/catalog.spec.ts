// WEB TESTS: product list behaviour.
import { test, expect } from '../fixtures';
import type { InventoryPage } from '../pages/InventoryPage';

test.describe('Product list', () => {
  test('shows products @smoke', async ({ loggedIn }) => {
    await expect(loggedIn.items).not.toHaveCount(0);
  });

  // Guide: read every price before sorting, sort, then read again. An empty list counts as "sorted",
  // so first prove we really read one real price per product; then check nothing was lost or changed.
  async function sortedPrices(page: InventoryPage, option: 'lohi' | 'hilo') {
    const before = await page.prices();
    expect(before.length, 'no prices were read, so a sort check would pass on an empty list').toBeGreaterThan(1);
    expect(before, 'one price per product').toHaveLength(await page.items.count());
    expect(before.every(Number.isFinite), `every price should be a number, got ${before.join(', ')}`).toBe(true);

    await page.sortSelect.selectOption(option);
    const after = await page.prices();
    expect([...after].sort((a, b) => a - b), 'sorting should only reorder the prices').toEqual([...before].sort((a, b) => a - b));
    return after;
  }

  test('sorts by price, low to high', async ({ loggedIn }) => {
    const prices = await sortedPrices(loggedIn, 'lohi');
    expect(prices).toEqual([...prices].sort((a, b) => a - b));
  });

  test('sorts by price, high to low', async ({ loggedIn }) => {
    const prices = await sortedPrices(loggedIn, 'hilo');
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

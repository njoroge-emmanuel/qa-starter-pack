// WEB TESTS: automated accessibility (WCAG 2.1 AA) with axe-core.
// Automated scans catch only part of accessibility issues; the rest need manual checks
// with keyboard, VoiceOver and TalkBack (see docs/walkthrough.md, Stage 6).
import AxeBuilder from '@axe-core/playwright';
import type { Page, TestInfo } from '@playwright/test';
import { test, expect } from '../fixtures';

// Demo mode reports the practice shop's known issues without failing, because we can't fix that site.
// It applies ONLY to the practice shop: on any other site (your own app) serious issues always fail,
// even if DEMO_MODE was left on by mistake. DEMO_MODE=false makes the practice shop strict too.
const PRACTICE_SHOP_HOST = 'www.saucedemo.com';
const onPracticeShop = new URL(process.env.BASE_URL ?? `https://${PRACTICE_SHOP_HOST}`).hostname === PRACTICE_SHOP_HOST;
const demoMode = onPracticeShop && (process.env.DEMO_MODE ?? 'true') === 'true';

async function seriousViolations(page: Page, testInfo: TestInfo) {
  const results = await new AxeBuilder({ page })
    .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa'])
    .analyze();
  await testInfo.attach('axe-results.json', {
    body: JSON.stringify(results.violations, null, 2),
    contentType: 'application/json',
  });
  return results.violations
    .filter((v) => v.impact === 'serious' || v.impact === 'critical')
    .map((v) => `${v.id} (${v.impact}): ${v.help} - ${v.nodes.length} element(s)`);
}

test.describe('Accessibility', () => {
  test('login page @a11y', async ({ page, loginPage }, testInfo) => {
    await loginPage.goto();
    const issues = await seriousViolations(page, testInfo);
    if (demoMode && issues.length) test.info().annotations.push({ type: 'a11y (demo, not blocking)', description: issues.join('\n') });
    else expect(issues, issues.join('\n')).toEqual([]);
  });

  test('product list @a11y', async ({ page, loggedIn }, testInfo) => {
    const issues = await seriousViolations(page, testInfo);
    if (demoMode && issues.length) test.info().annotations.push({ type: 'a11y (demo, not blocking)', description: issues.join('\n') });
    else expect(issues, issues.join('\n')).toEqual([]);
  });
});

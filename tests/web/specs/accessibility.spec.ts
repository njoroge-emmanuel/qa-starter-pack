// WEB TESTS: automated accessibility (WCAG 2.1 AA) with axe-core.
// Automated scans catch only part of accessibility issues; the rest need manual checks
// with keyboard, VoiceOver and TalkBack (see docs/walkthrough.md, Stage 6).
import AxeBuilder from '@axe-core/playwright';
import type { Page, TestInfo } from '@playwright/test';
import { test, expect } from '../fixtures';

// DEMO_MODE=true (the default) tolerates the practice shop's known issues so the pipeline stays green.
// Set DEMO_MODE=false in .env for your own app: then serious issues fail the build.
const demoMode = (process.env.DEMO_MODE ?? 'true') === 'true';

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

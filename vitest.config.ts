import { defineConfig } from 'vitest/config';

export default defineConfig({
  test: {
    // Only the Node service tests. Playwright tests in tests/ are run by Playwright, not Vitest.
    include: ['services/node-tasks/tests/**/*.test.ts'],
    reporters: ['default', 'junit'],
    outputFile: { junit: 'reports/node-junit.xml' },
  },
});

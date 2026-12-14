import { defineConfig } from 'vitest/config';

export default defineConfig({
  test: {
    // Only the Node service tests. Playwright tests in tests/ are run by Playwright, not Vitest.
    include: ['services/node-tasks/tests/**/*.test.ts'],
    // The JUnit file name is set per suite by the Makefile (--outputFile.junit=reports/junit/node-<suite>.xml),
    // so unit and backend runs never overwrite each other.
    reporters: ['default', 'junit'],
    outputFile: { junit: 'reports/junit/node-adhoc.xml' },
  },
});

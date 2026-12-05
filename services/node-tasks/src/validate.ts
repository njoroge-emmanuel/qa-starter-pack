// Business rules for a new task. Mirrors services/go-tasks/tasks.go.
// Tested by unit tests in tests/validate.test.ts.

export const MAX_TITLE_LENGTH = 200;
export const PRIORITIES = ['low', 'medium', 'high'] as const;
export type Priority = (typeof PRIORITIES)[number];

export interface NewTask {
  title?: unknown;
  priority?: unknown;
}

export interface ValidTask {
  title: string;
  priority: Priority;
}

export class ValidationError extends Error {}

export function validateTask(input: NewTask): ValidTask {
  if (typeof input.title !== 'string' || input.title.trim() === '') {
    throw new ValidationError('title is required');
  }
  const title = input.title.trim();
  // [...title] counts characters, not UTF-16 code units, so emoji count as one.
  if ([...title].length > MAX_TITLE_LENGTH) {
    throw new ValidationError('title must be 200 characters or fewer');
  }

  const raw = input.priority ?? 'medium';
  if (typeof raw !== 'string') {
    throw new ValidationError('priority must be one of: low, medium, high');
  }
  const priority = (raw === '' ? 'medium' : raw.toLowerCase()) as Priority;
  if (!PRIORITIES.includes(priority)) {
    throw new ValidationError('priority must be one of: low, medium, high');
  }
  return { title, priority };
}

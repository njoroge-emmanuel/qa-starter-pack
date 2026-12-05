// UNIT TESTS: one function, no server, no network.
// Run: make test-unit   (or: npx vitest run services/node-tasks/tests/validate.test.ts)
import { describe, expect, it } from 'vitest';
import { validateTask, ValidationError } from '../src/validate';

describe('validateTask', () => {
  it.each([
    ['valid task', { title: 'Write tests', priority: 'high' }, { title: 'Write tests', priority: 'high' }],
    ['priority defaults to medium', { title: 'Write tests' }, { title: 'Write tests', priority: 'medium' }],
    ['empty priority defaults to medium', { title: 'Write tests', priority: '' }, { title: 'Write tests', priority: 'medium' }],
    ['priority is case-insensitive', { title: 'Write tests', priority: 'HIGH' }, { title: 'Write tests', priority: 'high' }],
    ['title is trimmed', { title: '  Write tests  ', priority: 'low' }, { title: 'Write tests', priority: 'low' }],
    ['title at limit (200)', { title: 'a'.repeat(200) }, { title: 'a'.repeat(200), priority: 'medium' }],
    ['emoji count as one character', { title: '🚀'.repeat(200) }, { title: '🚀'.repeat(200), priority: 'medium' }],
  ])('accepts: %s', (_name, input, expected) => {
    expect(validateTask(input)).toEqual(expected);
  });

  it.each([
    ['missing title', { priority: 'low' }, 'title is required'],
    ['empty title', { title: '' }, 'title is required'],
    ['spaces-only title', { title: '   ' }, 'title is required'],
    ['title is not text', { title: 42 }, 'title is required'],
    ['title over limit (201)', { title: 'a'.repeat(201) }, '200 characters'],
    ['unknown priority', { title: 'x', priority: 'urgent' }, 'priority must be'],
    ['priority is not text', { title: 'x', priority: 3 }, 'priority must be'],
  ])('rejects: %s', (_name, input, message) => {
    expect(() => validateTask(input)).toThrow(ValidationError);
    expect(() => validateTask(input)).toThrow(message);
  });
});

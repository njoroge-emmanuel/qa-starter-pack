// API TESTS: black-box tests over real HTTP, exactly as a mobile app or website would call the API.
// They don't know how the service is built (Go, Node or Python) - only its contract (openapi.yaml).
// Run: make test-api   (starts the sample Go service automatically)
import { test, expect } from '@playwright/test';

const taskShape = {
  id: expect.any(Number),
  title: expect.any(String),
  priority: expect.stringMatching(/^(low|medium|high)$/),
  done: expect.any(Boolean),
};

test.describe('Tasks API', () => {
  test('health check responds @smoke', async ({ request }) => {
    const res = await request.get('/health');
    expect(res.status()).toBe(200);
    expect(await res.json()).toEqual({ status: 'ok' });
  });

  test('create a task, then read it back @smoke', async ({ request }) => {
    const create = await request.post('/tasks', { data: { title: 'API test task', priority: 'high' } });
    expect(create.status()).toBe(201);
    const created = await create.json();
    expect(created).toEqual({ ...taskShape, title: 'API test task', priority: 'high', done: false });

    // Use the id the API returned - never assume an id, other tests run in parallel.
    const read = await request.get(`/tasks/${created.id}`);
    expect(read.status()).toBe(200);
    expect(await read.json()).toEqual(created);
  });

  test('list includes a newly created task', async ({ request }) => {
    const created = await (await request.post('/tasks', { data: { title: 'Listed task' } })).json();
    const list = await request.get('/tasks');
    expect(list.status()).toBe(200);
    const body = await list.json();
    expect(Array.isArray(body)).toBe(true);
    expect(body).toContainEqual(created);
    for (const item of body) expect(item).toEqual(taskShape); // every item matches the contract
  });

  test('responses are JSON with security headers', async ({ request }) => {
    const res = await request.get('/health');
    expect(res.headers()['content-type']).toContain('application/json');
    expect(res.headers()['x-content-type-options']).toBe('nosniff');
  });

  test.describe('rejects bad input with a clear 400 error', () => {
    const badBodies: [string, unknown][] = [
      ['missing title', { priority: 'low' }],
      ['empty title', { title: '' }],
      ['title over 200 characters', { title: 'a'.repeat(201) }],
      ['unknown priority', { title: 'x', priority: 'urgent' }],
      ['unexpected field', { title: 'x', isAdmin: true }],
      ['title is a number', { title: 123 }],
    ];
    for (const [name, data] of badBodies) {
      test(name, async ({ request }) => {
        const res = await request.post('/tasks', { data });
        expect(res.status()).toBe(400);
        expect((await res.json()).error).toEqual(expect.any(String));
      });
    }
  });

  test('missing task returns 404', async ({ request }) => {
    const res = await request.get('/tasks/999999');
    expect(res.status()).toBe(404);
  });

  test('invalid id returns 400', async ({ request }) => {
    expect((await request.get('/tasks/abc')).status()).toBe(400);
  });

  test('responds within 500 ms', async ({ request }) => {
    const start = Date.now();
    await request.get('/tasks');
    expect(Date.now() - start).toBeLessThan(500);
  });
});

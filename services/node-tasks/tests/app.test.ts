// BACKEND TESTS: the real Express app, called in memory with Supertest (no port opened).
// Run: make test-backend   (or: npx vitest run services/node-tasks/tests/app.test.ts)
import request from 'supertest';
import { beforeEach, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';

let app: ReturnType<typeof createApp>;
beforeEach(() => {
  app = createApp(); // fresh, empty store for every test
});

describe('Tasks API (backend)', () => {
  it('reports healthy', async () => {
    await request(app).get('/health').expect(200, { status: 'ok' });
  });

  it('creates a task and fetches it back', async () => {
    const created = await request(app).post('/tasks').send({ title: 'Ship it', priority: 'high' }).expect(201);
    expect(created.body).toEqual({ id: 1, title: 'Ship it', priority: 'high', done: false });

    const fetched = await request(app).get('/tasks/1').expect(200);
    expect(fetched.body).toEqual(created.body);
  });

  it.each([
    ['broken JSON', '{"title":', 400],
    ['unknown field', { title: 'x', admin: true }, 400],
    ['missing title', { priority: 'low' }, 400],
    ['bad priority', { title: 'x', priority: 'urgent' }, 400],
  ])('rejects %s', async (_name, body, status) => {
    const req = request(app).post('/tasks').set('Content-Type', 'application/json');
    const res = await req.send(body as object);
    expect(res.status).toBe(status);
    expect(res.body.error).toBeTruthy();
  });

  it.each([
    ['non-numeric id', '/tasks/abc', 400],
    ['zero id', '/tasks/0', 400],
    ['missing task', '/tasks/999', 404],
  ])('handles %s', async (_name, path, status) => {
    await request(app).get(path).expect(status);
  });

  it('rejects a body over 1 MB', async () => {
    await request(app).post('/tasks').send({ title: 'a'.repeat(2 * 1024 * 1024) }).expect(413);
  });

  it('does not reveal the framework in headers', async () => {
    const res = await request(app).get('/health');
    expect(res.headers['x-powered-by']).toBeUndefined();
  });
});

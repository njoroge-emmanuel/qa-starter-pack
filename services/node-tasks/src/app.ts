// HTTP routes. Backend tests in tests/app.test.ts call createApp() directly with Supertest.
import express, { NextFunction, Request, Response } from 'express';
import { validateTask, ValidationError } from './validate';

interface Task {
  id: number;
  title: string;
  priority: string;
  done: boolean;
}

export function createApp() {
  const tasks = new Map<number, Task>();
  let nextId = 1;

  const app = express();
  app.disable('x-powered-by');
  app.use(express.json({ limit: '1mb' }));

  app.get('/health', (_req, res) => {
    res.json({ status: 'ok' });
  });

  app.get('/tasks', (_req, res) => {
    res.json([...tasks.values()]);
  });

  app.post('/tasks', (req, res) => {
    const allowed = ['title', 'priority'];
    const body = req.body ?? {};
    if (typeof body !== 'object' || Object.keys(body).some((k) => !allowed.includes(k))) {
      return res.status(400).json({ error: 'request body must be valid JSON with only title and priority' });
    }
    try {
      const valid = validateTask(body);
      const task: Task = { id: nextId++, ...valid, done: false };
      tasks.set(task.id, task);
      return res.status(201).json(task);
    } catch (err) {
      if (err instanceof ValidationError) return res.status(400).json({ error: err.message });
      throw err;
    }
  });

  app.get('/tasks/:id', (req, res) => {
    const id = Number(req.params.id);
    if (!Number.isInteger(id) || id < 1) {
      return res.status(400).json({ error: 'id must be a positive whole number' });
    }
    const task = tasks.get(id);
    if (!task) return res.status(404).json({ error: 'task not found' });
    return res.json(task);
  });

  // Malformed JSON and oversized bodies land here.
  app.use((err: { status?: number; type?: string }, _req: Request, res: Response, _next: NextFunction) => {
    if (err.type === 'entity.too.large') return res.status(413).json({ error: 'request body too large' });
    if (err.status === 400) return res.status(400).json({ error: 'request body must be valid JSON' });
    return res.status(500).json({ error: 'internal error' });
  });

  return app;
}

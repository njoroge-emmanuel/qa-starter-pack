// LOAD AND PERFORMANCE TESTS with k6.
// Default target: the sample Go API running locally (safe to hammer - it's yours).
//
// Pick a profile with -e PROFILE=...
//   smoke  - 1 user, 30 s: does the script work? (runs in CI)
//   load   - normal expected traffic, 5 min
//   stress - well above normal, to find the breaking point
//   spike  - a sudden burst, then back to normal
//   soak   - moderate traffic for 30 min, to find memory leaks and slow degradation
//
// Run: make test-load PROFILE=load
// ONLY run this against systems you own or have written permission to test.
import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE = __ENV.API_BASE_URL || 'http://localhost:8080';
const PROFILE = __ENV.PROFILE || 'smoke';

const profiles = {
  smoke: { vus: 1, duration: '30s' },
  load: {
    stages: [
      { duration: '1m', target: 20 },
      { duration: '3m', target: 20 },
      { duration: '1m', target: 0 },
    ],
  },
  stress: {
    stages: [
      { duration: '1m', target: 50 },
      { duration: '2m', target: 100 },
      { duration: '2m', target: 200 },
      { duration: '1m', target: 0 },
    ],
  },
  spike: {
    stages: [
      { duration: '30s', target: 5 },
      { duration: '10s', target: 200 },
      { duration: '1m', target: 200 },
      { duration: '10s', target: 5 },
      { duration: '30s', target: 0 },
    ],
  },
  soak: {
    stages: [
      { duration: '2m', target: 20 },
      { duration: '26m', target: 20 },
      { duration: '2m', target: 0 },
    ],
  },
};

if (!profiles[PROFILE]) {
  throw new Error(`Unknown PROFILE "${PROFILE}". Use one of: ${Object.keys(profiles).join(', ')}`);
}

export const options = {
  ...profiles[PROFILE],
  // Pass/fail rules. Agree these numbers with your team; they are the "performance budget".
  thresholds: {
    http_req_failed: ['rate<0.01'], // fewer than 1% of requests fail
    http_req_duration: ['p(95)<300', 'p(99)<800'], // 95% under 300 ms, 99% under 800 ms
    checks: ['rate>0.99'],
  },
};

const headers = { 'Content-Type': 'application/json' };

export default function () {
  // A realistic mix: create a task, read it back, check health.
  // (GET /tasks is left out on purpose: the in-memory list grows during the test and would skew timings.)
  const created = http.post(`${BASE}/tasks`, JSON.stringify({ title: `load ${__VU}-${__ITER}`, priority: 'low' }), {
    headers,
    tags: { name: 'POST /tasks' },
  });
  check(created, { 'create returns 201': (r) => r.status === 201 });

  if (created.status === 201) {
    const id = created.json('id');
    const read = http.get(`${BASE}/tasks/${id}`, { tags: { name: 'GET /tasks/{id}' } });
    check(read, { 'read returns 200': (r) => r.status === 200 });
  }

  const health = http.get(`${BASE}/health`, { tags: { name: 'GET /health' } });
  check(health, { 'health returns 200': (r) => r.status === 200 });

  sleep(1); // think time between actions, like a real user
}

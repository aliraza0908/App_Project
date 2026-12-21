// Talaash load test (k6). Run against YOUR OWN deployment only.
//
//   k6 run tools/loadtest.js                      # default: light
//   SCENARIO=load100  k6 run tools/loadtest.js
//   SCENARIO=load500  k6 run tools/loadtest.js
//   SCENARIO=load1000 k6 run tools/loadtest.js
//   SCENARIO=spike    k6 run tools/loadtest.js
//   SCENARIO=endurance k6 run tools/loadtest.js
//   BASE_URL=https://your-deployment.example k6 run tools/loadtest.js
//
// IMPORTANT — what this can and cannot prove:
// The live site is a static Flutter build on GitHub Pages and the
// backend is Google-managed Firebase (Auth + Firestore). Running
// 500-1,000 virtual users against GitHub Pages / Firebase shared
// infrastructure would be abuse of someone else's service and is
// NOT done. The 100/500/1,000 stages below exist so the SAME script
// can be run unchanged against a self-owned production deployment
// (own hosting + Blaze Firebase project or own backend) before a
// public launch. Until then, capacity is assessed analytically
// from Firestore quotas — see docs/TESTING_REPORT.md section 4.
// The measured light test (175 requests, 0 errors) proves the page
// serves correctly under light concurrency; it does NOT guarantee
// 1,000 concurrent users.
import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE = __ENV.BASE_URL || 'https://aliraza0908.github.io/App_Project/';
const SCENARIO = __ENV.SCENARIO || 'light';

const SCENARIOS = {
  // Safe against the current live deployment.
  light: [
    { duration: '30s', target: 5 },
    { duration: '1m', target: 10 },
    { duration: '30s', target: 20 },
    { duration: '30s', target: 0 },
  ],
  // Expected-load scenarios for a self-owned production deployment.
  load100: [
    { duration: '2m', target: 100 },
    { duration: '5m', target: 100 },
    { duration: '1m', target: 0 },
  ],
  load500: [
    { duration: '3m', target: 500 },
    { duration: '5m', target: 500 },
    { duration: '1m', target: 0 },
  ],
  load1000: [
    { duration: '5m', target: 1000 },
    { duration: '10m', target: 1000 },
    { duration: '2m', target: 0 },
  ],
  // Sudden surge, then recovery.
  spike: [
    { duration: '1m', target: 50 },
    { duration: '30s', target: 500 },
    { duration: '2m', target: 500 },
    { duration: '1m', target: 50 },
    { duration: '1m', target: 0 },
  ],
  // Long soak at expected load (extend for a real endurance run).
  endurance: [
    { duration: '5m', target: 100 },
    { duration: '55m', target: 100 },
    { duration: '5m', target: 0 },
  ],
};

export const options = {
  stages: SCENARIOS[SCENARIO] || SCENARIOS.light,
  thresholds: {
    http_req_failed: ['rate<0.01'],
    http_req_duration: ['p(95)<2000'],
  },
};

export default function () {
  const res = http.get(BASE);
  check(res, { 'status is 200': (r) => r.status === 200 });
  sleep(1);
}

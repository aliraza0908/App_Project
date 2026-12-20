// Talaash load test (k6). Run against YOUR OWN deployment only.
//   k6 run tools/loadtest.js
//   BASE_URL=https://your-deployment.example k6 run tools/loadtest.js
// Stages model load / stress / spike / endurance on the static web app.
// Firestore/Auth are Google-managed: load-testing them directly is
// against Firebase terms for shared infrastructure; test your own
// backend instead if one is added later.
import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE = __ENV.BASE_URL || 'https://aliraza0908.github.io/App_Project/';

export const options = {
  stages: [
    { duration: '1m', target: 20 },   // load: ramp to 20 VUs
    { duration: '2m', target: 20 },   // load: steady
    { duration: '1m', target: 100 },  // stress: push to 100 VUs
    { duration: '30s', target: 200 }, // spike
    { duration: '1m', target: 20 },   // recover
    { duration: '5m', target: 20 },   // endurance (extend to 30m+ for real soak)
    { duration: '30s', target: 0 },
  ],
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

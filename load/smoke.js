// Local k6 smoke against /api/v1. Needs LOAD_TEST=true on the API.
import http from 'k6/http';
import { check } from 'k6';

const BASE = __ENV.API_BASE || 'http://127.0.0.1:8081/api/v1';

export const options = {
  vus: 5,
  duration: '20s',
  thresholds: {
    http_req_failed: ['rate<0.05'],
  },
};

/**
 * Default VU loop: log in, then read wallet and history.
 * Local only. Do not point this at production.
 */
export default function smoke() {
  // Login as a seeded load user. Password comes from the local fixture, not this comment.
  const login = http.post(
    `${BASE}/auth/login`,
    JSON.stringify({ login: 'load0001@zelqopay.test', password: 'password', device: 'k6' }),
    { headers: { 'Content-Type': 'application/json', Accept: 'application/json' } },
  );
  check(login, { 'login 200': (r) => r.status === 200 });
  const token = login.json('token');
  const headers = { Authorization: `Bearer ${token}`, Accept: 'application/json' };
  // Wallet and history are read-only checks after login.
  check(http.get(`${BASE}/wallet`, { headers }), { 'wallet 200': (r) => r.status === 200 });
  check(http.get(`${BASE}/transactions?page=1&per_page=15`, { headers }), { 'history 200': (r) => r.status === 200 });
}

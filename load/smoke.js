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

export default function smoke() {
  const login = http.post(
    `${BASE}/auth/login`,
    JSON.stringify({ login: 'load0001@zelqopay.test', password: 'password', device: 'k6' }),
    { headers: { 'Content-Type': 'application/json', Accept: 'application/json' } },
  );
  check(login, { 'login 200': (r) => r.status === 200 });
  const token = login.json('token');
  const headers = { Authorization: `Bearer ${token}`, Accept: 'application/json' };
  check(http.get(`${BASE}/wallet`, { headers }), { 'wallet 200': (r) => r.status === 200 });
  check(http.get(`${BASE}/transactions?page=1&per_page=15`, { headers }), { 'history 200': (r) => r.status === 200 });
}

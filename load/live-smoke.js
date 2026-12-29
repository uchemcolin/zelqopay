// Live read-only smoke. One VU, login once, stay under the 60 reads/minute limit.
// Live scripts must stay read-only and under the API rate limits.
import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE = __ENV.API_BASE || 'https://zelqopay-laravel-go-backend-production-gfzgo4.laravel.cloud/api/v1';
const LOGIN = __ENV.LOAD_LOGIN || 'ada@zelqopay.test';
const PASSWORD = __ENV.LOAD_PASSWORD || 'password';

export const options = {
  vus: 1,
  duration: '30s',
  thresholds: {
    http_req_failed: ['rate<0.05'],
    http_req_duration: ['p(95)<2000'],
    checks: ['rate>0.95'],
  },
};

/**
 * Logs in once before VUs start. Credentials come from env, not from comments.
 * Live smoke must stay read-only after this setup login.
 */
export function setup() {
  // Login step: one POST so the default loop can reuse the token.
  const login = http.post(
    `${BASE}/auth/login`,
    JSON.stringify({ login: LOGIN, password: PASSWORD, device: 'k6-live' }),
    { headers: { 'Content-Type': 'application/json', Accept: 'application/json' } },
  );
  check(login, { 'setup login 200': (r) => r.status === 200 });
  const token = login.json('token');
  if (!token) {
    throw new Error(`live login failed with status ${login.status}`);
  }
  return { token };
}

/**
 * Default VU loop: GET /me, /wallet, and /transactions only.
 * Sleep keeps the live run under the 60 reads/minute limit. No transfers.
 */
export default function liveSmoke(data) {
  const headers = { Authorization: `Bearer ${data.token}`, Accept: 'application/json' };
  // Wallet step: read-only GETs. Do not POST funding, transfers, or withdrawals on live.
  check(http.get(`${BASE}/me`, { headers }), { 'me 200': (r) => r.status === 200 });
  check(http.get(`${BASE}/wallet`, { headers }), { 'wallet 200': (r) => r.status === 200 });
  check(http.get(`${BASE}/transactions?page=1&per_page=15`, { headers }), { 'history 200': (r) => r.status === 200 });
  sleep(3.2);
}

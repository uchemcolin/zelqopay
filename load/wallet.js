// Local wallet journey with transfers. Do not point this at Laravel Cloud or Supabase.
import http from 'k6/http';
import { check, sleep } from 'k6';
import { SharedArray } from 'k6/data';

const BASE = __ENV.API_BASE || 'http://127.0.0.1:8081/api/v1';
const USERS = Number(__ENV.LOAD_USERS || 2000);

const accounts = new SharedArray('accounts', () => {
  const rows = [];
  for (let i = 1; i <= USERS; i += 1) {
    rows.push(`load${String(i).padStart(4, '0')}@zelqopay.test`);
  }
  return rows;
});

export const options = {
  stages: [
    { duration: '20s', target: 20 },
    { duration: '40s', target: 50 },
    { duration: '40s', target: 100 },
    { duration: '20s', target: 0 },
  ],
  thresholds: {
    http_req_failed: ['rate<0.05'],
    http_req_duration: ['p(95)<1500'],
  },
};

function login(email) {
  const res = http.post(
    `${BASE}/auth/login`,
    JSON.stringify({ login: email, password: 'password', device: 'k6' }),
    { headers: { 'Content-Type': 'application/json', Accept: 'application/json' } },
  );
  check(res, { 'login 200': (r) => r.status === 200 });
  return res.json('token');
}

export default function walletJourney() {
  const email = accounts[(__VU - 1) % accounts.length];
  const peer = accounts[__VU % accounts.length];
  const token = login(email);
  if (!token) {
    sleep(1);
    return;
  }

  const headers = {
    Authorization: `Bearer ${token}`,
    Accept: 'application/json',
    'Content-Type': 'application/json',
  };

  const me = http.get(`${BASE}/me`, { headers });
  const wallet = http.get(`${BASE}/wallet`, { headers });
  const history = http.get(`${BASE}/transactions?page=1&per_page=15`, { headers });
  check(me, { 'me 200': (r) => r.status === 200 });
  check(wallet, { 'wallet 200': (r) => r.status === 200 });
  check(history, { 'history 200': (r) => r.status === 200 });

  if (__ITER % 4 === 0) {
    const transfer = http.post(
      `${BASE}/transfers`,
      JSON.stringify({ recipient: peer, amount_kobo: 100 }),
      { headers: { ...headers, 'Idempotency-Key': `k6-${__VU}-${__ITER}-${Date.now()}` } },
    );
    check(transfer, { 'transfer accepted': (r) => r.status === 201 || r.status === 200 || r.status === 409 });
  }

  sleep(0.3);
}

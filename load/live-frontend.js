// Live Nuxt HTML smoke. It does not log in or call the API.
// Live scripts must stay read-only and under rate limits.
import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE = __ENV.WEB_BASE || 'https://zelqopay-web.zelqopay.workers.dev';
const PATHS = ['/', '/login', '/register', '/history', '/notifications', '/kyc', '/admin'];

export const options = {
  vus: 1,
  duration: '20s',
  thresholds: {
    http_req_failed: ['rate<0.05'],
    http_req_duration: ['p(95)<3000'],
    checks: ['rate>0.95'],
  },
};

/**
 * Default VU loop: GET public HTML routes and check status, content type, and brand.
 * No login, no API writes. Sleep keeps the live frontend run under rate limits.
 */
export default function liveFrontend() {
  for (const path of PATHS) {
    const res = http.get(`${BASE}${path}`, {
      headers: { Accept: 'text/html', 'User-Agent': 'ZelqoPay-live-k6/1.0' },
    });
    check(res, {
      [`${path} 200`]: (r) => r.status === 200,
      [`${path} html`]: (r) => String(r.headers['Content-Type'] || '').includes('text/html'),
      [`${path} brand`]: (r) => String(r.body || '').includes('ZelqoPay'),
    });
  }
  sleep(2);
}

import { readFile } from 'node:fs/promises';
import { setTimeout as sleep } from 'node:timers/promises';

const config = JSON.parse(await readFile(new URL('../vercel.json', import.meta.url), 'utf8'));
const base = new URL(process.argv[2] || config.env.APP_URL);
const results = [];

// Vercel builds independently of Actions. A healthy previous release must
// never satisfy the checks for a new push.
async function waitForRevision(expected) {
    const deadline = Date.now() + 5 * 60_000;
    let last = 'unknown';
    while (Date.now() < deadline) {
        try {
            const response = await fetch(new URL('/api/mobile/ping', base), {
                redirect: 'error',
                signal: AbortSignal.timeout(10_000),
            });
            last = response.ok ? (await response.json()).revision ?? 'unknown' : `HTTP ${response.status}`;
            if (last === expected) return;
        } catch (error) {
            last = error.message;
        }
        console.log(`Waiting for Vercel to serve ${expected} (currently ${last}).`);
        await sleep(10_000);
    }
    throw new Error(`Production did not reach ${expected}. Last response: ${last}. Check Vercel deployment logs.`);
}

async function check(path, expectedStatus, options = {}) {
    const response = await fetch(new URL(path, base), {
        redirect: 'manual',
        signal: AbortSignal.timeout(30000),
        headers: { Accept: 'application/json', ...options.headers },
        ...options,
    });
    const body = await response.text();
    const allowedStatuses = Array.isArray(expectedStatus) ? expectedStatus : [expectedStatus];
    if (!allowedStatuses.includes(response.status)) {
        const hint = response.status === 404 && path.startsWith('/api/mobile/profile/')
            ? ' Deploy the current profile backend before releasing the Android app.'
            : '';
        throw new Error(`${options.method ?? 'GET'} ${path}: expected ${allowedStatuses.join(' or ')}, received ${response.status}.${hint}`);
    }
    results.push({ path, status: response.status });
    return { response, body };
}

try {
    if (process.env.EXPECTED_GIT_SHA) await waitForRevision(process.env.EXPECTED_GIT_SHA);
    const ping = await check('/api/mobile/ping', 200);
    if (JSON.parse(ping.body).status !== 'ok') throw new Error('Mobile health check failed.');
    await check('/api/mobile/me', 401);
    for (const action of ['send-otp', 'verify-otp', 'reset']) {
        const result = await check(`/api/mobile/forgot-password/${action}`, 422, {
            method: 'POST',
            headers: { Accept: 'application/json', 'Content-Type': 'application/json' },
            body: '{}',
        });
        if (!JSON.parse(result.body).errors?.email) throw new Error(`Missing email validation for ${action}.`);
    }
    // Reject an older backend before an OTP-enabled Android release reaches users.
    // Authentication runs first, so these probes send no mail or account changes.
    for (const [path, method] of [
        ['/api/mobile/profile/otp/send', 'POST'],
        ['/api/mobile/profile/otp/verify', 'POST'],
        ['/api/mobile/profile/email', 'PATCH'],
        ['/api/mobile/profile/password', 'PATCH'],
    ]) {
        await check(path, 401, { method });
    }
    await check('/api/mobile/ai/chat', 401, { method: 'POST' });
    await check('/api/mobile/ai/chat/history', 401);
    await check('/api/mobile/ai/status', 401);
    await check('/api/mobile/profile/avatar', 401, { method: 'POST' });
    await check('/api/mobile/profile/avatar', 401, { method: 'DELETE' });
    await check('/api/task-alerts', 401);
    await check('/api/mobile/alerts', 401);
    await check('/api/mobile/device-tokens', 401, { method: 'POST' });
    await check('/api/cron/task-reminders', 403);
    const login = await check('/api/mobile/login', 422, {
        method: 'POST',
        headers: { Accept: 'application/json', 'Content-Type': 'application/json' },
        body: '{}',
    });
    const errors = JSON.parse(login.body).errors;
    if (!errors?.email || !errors?.password || !errors?.device_name) {
        throw new Error('Mobile login validation did not run.');
    }
    const page = await check('/sign-in', 200, { headers: { Accept: 'text/html' } });
    if (!page.body.includes('csrf-token')) throw new Error('Website CSRF token is missing.');
    await check('/sign-up', 200, { headers: { Accept: 'text/html' } });
    const assets = new Set([...page.body.matchAll(/(?:href|src)=["']([^"']*\/build\/[^"']+)["']/g)]
        .map((match) => new URL(match[1], base))
        .filter((url) => /\.(?:css|js)$/.test(url.pathname))
        .map((url) => url.pathname));
    if (assets.size < 2) throw new Error('Built CSS and JavaScript links are missing.');
    for (const asset of assets) {
        const result = await check(asset, 200);
        if (result.response.headers.get('content-type')?.includes('text/html')) {
            throw new Error(`${asset}: received HTML instead of a built asset.`);
        }
    }
    const index = await check('/index.php', [302, 403, 404]);
    if (index.response.status === 302) {
        const location = index.response.headers.get('location');
        const target = location && new URL(location, base);
        if (!target || target.origin !== base.origin || target.pathname !== '/dashboard') {
            throw new Error('/index.php redirected away from the application dashboard.');
        }
    }
    await check('/hot', 404);
    console.log(JSON.stringify({ origin: base.origin, passed: true, checks: results }, null, 2));
} catch (error) {
    console.error(JSON.stringify({ origin: base.origin, passed: false, checks: results, error: error.message }, null, 2));
    process.exitCode = 1;
}

import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';

// Pin the linked production target without committing .vercel/project.json or raw IDs.
const project = 'taskflow-ai-kh';
const team = 'rattnakvisals-projects';
const fingerprints = {
    VERCEL_PROJECT_ID: 'f374728a91877b01f62f36318cb5d57acbeec1f9518ad2f4f30e5438a7e147c5',
    VERCEL_ORG_ID: '332898dd9ba20943f95ff15104254c027e59669e23f3bfdae0d10961a8a6158c',
};

class ConfigurationError extends Error {}

function matches(key, value) {
    return typeof value === 'string' && createHash('sha256').update(value).digest('hex') === fingerprints[key];
}

function checkLink(name, projectId, orgId) {
    if (name !== project || !matches('VERCEL_PROJECT_ID', projectId) || !matches('VERCEL_ORG_ID', orgId)) {
        throw new ConfigurationError('Unexpected Vercel project or team. Verify the production linkage before changing secrets.');
    }
}

async function preflight() {
    const config = JSON.parse(await readFile(new URL('../vercel.json', import.meta.url)));
    if (config.env?.APP_URL !== `https://${project}.vercel.app` || config.git?.deploymentEnabled?.master !== true) {
        throw new ConfigurationError('Check vercel.json production APP_URL and master deployment settings.');
    }

    if (process.argv.includes('--local')) {
        const link = JSON.parse(await readFile(new URL('../.vercel/project.json', import.meta.url)));
        checkLink(link.projectName, link.projectId, link.orgId);
        return;
    }

    // Git integration needs no Actions credentials. Diagnose any retained CLI secrets individually.
    const wrong = Object.keys(fingerprints).filter(key => process.env[key] && !matches(key, process.env[key]));
    if (wrong.length) throw new ConfigurationError(`Incorrect GitHub secret(s): ${wrong.join(', ')}. Check .vercel/project.json.`);

    const token = process.env.VERCEL_TOKEN;
    if (!token) {
        console.log('No VERCEL_TOKEN configured. Skipping remote access check for native Git deployment.');
        return;
    }
    if (/\s/.test(token)) throw new ConfigurationError('Check VERCEL_TOKEN for whitespace.');

    // Resolve by trusted name and slug so a stale ID cannot redirect the API lookup.
    const response = await fetch(`https://api.vercel.com/v9/projects/${project}?slug=${team}`, {
        headers: { Authorization: `Bearer ${token}` },
        redirect: 'error',
        signal: AbortSignal.timeout(15000),
    });
    if (response.status === 401) throw new ConfigurationError('Vercel rejected VERCEL_TOKEN. Replace this GitHub secret.');
    if (response.status === 403 || response.status === 404) {
        throw new ConfigurationError('Check team membership, VERCEL_TOKEN access and project existence before rotating credentials.');
    }
    if (!response.ok) throw new ConfigurationError(`Vercel project lookup returned HTTP ${response.status}.`);
    const { name, id, accountId } = await response.json();
    checkLink(name, id, accountId);
}

// Never print API bodies, request details, or parser errors containing input.
try {
    await preflight();
    console.log('Vercel configuration checks passed.');
} catch (error) {
    console.error(error instanceof ConfigurationError ? error.message : 'Cannot read Vercel configuration or reach the API.');
    process.exitCode = 1;
}

#!/usr/bin/env node

/**
 * Greyboard CLI Runner (Windows / Linux / macOS)
 *
 * Usage:
 *   greyboard run [--verbose]  - Start API + Web simultaneously
 *   greyboard api              - Start only the .NET API
 *   greyboard web              - Start only the Angular web app
 *   greyboard stop             - Stop anything on the API / Web ports
 *   greyboard status           - Show whether API / Web / SQL / RabbitMQ are up
 *   greyboard doctor           - Check prerequisites and ports
 *   greyboard help
 */

import { spawn, spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import net from 'node:net';
import os from 'node:os';

const ROOT_DIR = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const API_PROJECT = resolve(ROOT_DIR, 'services', 'api', 'FCAI.Greyboard.API');
const WEB_DIR = resolve(ROOT_DIR, 'apps', 'web');
const API_PORT = 5112;
const WEB_PORT = 4200;
const isWin = os.platform() === 'win32';

const c = {
  reset: '\x1b[0m', bold: '\x1b[1m', dim: '\x1b[2m',
  cyan: '\x1b[36m', green: '\x1b[32m', yellow: '\x1b[33m',
  red: '\x1b[31m', magenta: '\x1b[35m', blue: '\x1b[34m', gray: '\x1b[90m',
};

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const ts = () => new Date().toTimeString().slice(0, 8);
const strip = (s) => s.replace(/\x1b\[[0-9;]*[A-Za-z]/g, '');

function banner() {
  console.log(`
${c.cyan}${c.bold}╔════════════════════════════════════════════════════════════╗
║                 Greyboard LMS Project Runner               ║
╚════════════════════════════════════════════════════════════╝${c.reset}
`);
}

async function isPortListening(port, timeout = 800) {
  const probe = (host) => new Promise((res) => {
    const s = new net.Socket();
    s.setTimeout(timeout);
    s.once('connect', () => { s.destroy(); res(true); });
    s.once('timeout', () => { s.destroy(); res(false); });
    s.once('error', () => res(false));
    s.connect(port, host);
  });
  // Angular's dev server may bind IPv6 only (::1), so probe both loopbacks
  return (await probe('127.0.0.1')) || (await probe('::1'));
}

function has(cmd, args = ['--version']) {
  try {
    const r = isWin
      ? spawnSync(process.env.ComSpec || 'cmd.exe', ['/d', '/s', '/c', [cmd, ...args].join(' ')], { stdio: 'pipe', encoding: 'utf-8' })
      : spawnSync(cmd, args, { stdio: 'pipe', encoding: 'utf-8' });
    return r.status === 0 ? (r.stdout || '').trim().split(/\r?\n/)[0] : null;
  } catch { return null; }
}

function killTree(child) {
  if (!child || child.exitCode !== null) return;
  try {
    if (isWin) spawnSync('taskkill', ['/pid', String(child.pid), '/T', '/F'], { stdio: 'ignore' });
    else process.kill(-child.pid, 'SIGTERM');
  } catch {}
}

function killPort(port) {
  if (isWin) {
    spawnSync('powershell', ['-NoProfile', '-Command',
      `Get-NetTCPConnection -LocalPort ${port} -State Listen -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.OwningProcess -Force -ErrorAction SilentlyContinue }`],
      { stdio: 'ignore' });
  } else {
    spawnSync('sh', ['-c', `fuser -k ${port}/tcp`], { stdio: 'ignore' });
  }
}

/* ---------------------------------------------------------------------------
 * Log formatting: startup noise is hidden, runtime logs are tagged and colored
 * ------------------------------------------------------------------------- */
const TAG = {
  api: `${c.magenta}${c.bold}API${c.reset}`,
  web: `${c.blue}${c.bold}WEB${c.reset}`,
};

const NOISE = [
  /warning NU\d+/, /^\s*Building\.\.\./, /^npm warn/i,
  /^\s*(FROM|WHERE|SELECT|INNER JOIN|LEFT JOIN|ORDER BY|OFFSET|FETCH|AND|SET|INSERT|UPDATE|DELETE)\b/,
  /^\s*(Executed DbCommand|Executing DbCommand)/, /^\s*\[?Parameters=/,
];

const skipping = { api: false, web: false };

function formatDevOtp(time, svc, msg) {
  const fields = {};
  for (const part of msg.slice('[DEV-OTP] '.length).split(' | ')) {
    const idx = part.indexOf('=');
    if (idx > 0) fields[part.slice(0, idx).trim()] = part.slice(idx + 1).trim().replace(/^"(.*)"$/, '$1');
  }
  const pad = ' '.repeat(13);
  const type = fields.Type || 'Verification';
  const lines = [
    `${c.gray}${time}${c.reset} ${TAG[svc]} ${c.yellow}${c.bold}╭─ DEV OTP · ${type} ${'─'.repeat(Math.max(4, 44 - type.length))}${c.reset}`,
  ];
  if (fields.To && fields.To !== '-') lines.push(`${pad}${c.yellow}│${c.reset} ${c.dim}To  ${c.reset} ${fields.To}`);
  if (fields.Code && fields.Code !== '-') lines.push(`${pad}${c.yellow}│${c.reset} ${c.dim}Code${c.reset} ${c.cyan}${c.bold}${fields.Code}${c.reset}`);
  if (fields.Link && fields.Link !== '-') lines.push(`${pad}${c.yellow}│${c.reset} ${c.dim}Link${c.reset} ${c.cyan}${fields.Link}${c.reset}`);
  lines.push(`${pad}${c.yellow}${c.bold}╰${'─'.repeat(58)}${c.reset}`);
  return lines.join('\n');
}

function formatLine(svc, raw, verbose) {
  const line = strip(raw).replace(/\s+$/, '');
  if (!line.trim()) return null;
  if (!verbose) {
    const isEntry = /^\[\d\d:\d\d:\d\d [A-Z]{3}\]/.test(line);
    // EF Core logs each SQL command as one entry followed by raw SQL lines: hide the whole block
    if (isEntry) skipping[svc] = /DbCommand/.test(line);
    if (skipping[svc] || NOISE.some((r) => r.test(line))) return null;
  }

  let body = line;
  // Serilog: "[19:16:55 INF] message"
  const m = line.match(/^\[(\d\d:\d\d:\d\d) (VRB|DBG|INF|WRN|ERR|FTL)\] (.*)$/);
  let time = ts();
  if (m) {
    time = m[1];
    const lvl = m[2];
    const msg = m[3];
    if (msg.startsWith('[DEV-OTP] ')) return formatDevOtp(time, svc, msg);
    const col = { INF: c.green, WRN: c.yellow, ERR: c.red, FTL: c.red, DBG: c.gray, VRB: c.gray }[lvl];
    if (msg.startsWith('[DEV-EMAIL] ')) {
      body = `${c.yellow}${c.bold}DEV-EMAIL${c.reset} ${msg.slice('[DEV-EMAIL] '.length)}`;
    } else if (/^Password reset token generated for user /.test(msg)) {
      body = `${col}${lvl}${c.reset} ${c.yellow}${c.bold}${msg}${c.reset}`;
    } else {
      body = `${col}${lvl}${c.reset} ${msg}`;
      // Highlight HTTP request lines: "HTTP GET /api/x responded 200 in 12 ms"
      body = body.replace(/\b(GET|POST|PUT|PATCH|DELETE)\b/, `${c.cyan}$1${c.reset}`)
        .replace(/responded (2\d\d)/, `responded ${c.green}$1${c.reset}`)
        .replace(/responded (4\d\d)/, `responded ${c.yellow}$1${c.reset}`)
        .replace(/responded (5\d\d)/, `responded ${c.red}$1${c.reset}`);
    }
  } else if (/error|exception|fail/i.test(line)) {
    body = `${c.red}${line}${c.reset}`;
  } else if (/^\s+at /.test(line)) {
    body = `${c.gray}${line}${c.reset}`;
  }
  return `${c.gray}${time}${c.reset} ${TAG[svc]} ${body}`;
}

/* ---------------------------------------------------------------------------
 * Service spawning
 * ------------------------------------------------------------------------- */
function spawnService(svc, command, args, cwd, onLine) {
  let cmd = command, finalArgs = args;
  if (isWin) {
    // Route through cmd.exe to avoid EINVAL when spawning .cmd shims on modern Node
    cmd = process.env.ComSpec || 'cmd.exe';
    const line = [command, ...args].map((a) => (/[\s^&|<>]/.test(a) ? `"${a}"` : a)).join(' ');
    // Outer quotes are stripped by cmd /s, keeping inner quoted paths intact
    finalArgs = ['/d', '/s', '/c', `"${line}"`];
  }
  const child = spawn(cmd, finalArgs, { cwd, shell: false, windowsVerbatimArguments: true, detached: !isWin, env: { ...process.env, FORCE_COLOR: '0', DOTNET_NOLOGO: '1' } });
  const feed = (buf) => buf.toString().split(/\r?\n/).forEach((l) => onLine(svc, l));
  child.stdout.on('data', feed);
  child.stderr.on('data', feed);
  return child;
}

async function waitFor(port, timeoutMs, child) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    if (child.exitCode !== null) return false;
    if (await isPortListening(port)) return true;
    await sleep(400);
  }
  return false;
}

function ensureWebDeps() {
  if (existsSync(resolve(WEB_DIR, 'node_modules'))) return;
  console.log(`${c.yellow}[!] apps/web/node_modules missing. Running npm install...${c.reset}`);
  const r = isWin
    ? spawnSync(process.env.ComSpec || 'cmd.exe', ['/d', '/s', '/c', 'npm install --legacy-peer-deps'], { cwd: WEB_DIR, stdio: 'inherit' })
    : spawnSync('npm', ['install', '--legacy-peer-deps'], { cwd: WEB_DIR, stdio: 'inherit' });
  if (r.status !== 0) { console.error(`${c.red}npm install failed.${c.reset}`); process.exit(1); }
  console.log(`${c.green}✓ Web dependencies installed.${c.reset}\n`);
}

async function cmdRun(args, only) {
  const verbose = args.includes('--verbose') || args.includes('-v');
  const runApi = only !== 'web';
  const runWeb = only !== 'api';

  banner();

  // ----- Section 1: Pre-flight --------------------------------------------
  console.log(`${c.green}${c.bold}▶ Starting Greyboard${c.reset}`);
  if (runApi) console.log(`  - Backend:   .NET 8 API on http://localhost:${API_PORT} (Swagger: /swagger)`);
  if (runWeb) console.log(`  - Frontend:  Angular on http://localhost:${WEB_PORT}`);
  console.log(`  - Mode:      parallel start${verbose ? ' (verbose logs)' : ''}\n`);

  if (runApi && !has('dotnet')) { console.error(`${c.red}[ERROR] .NET SDK not found.${c.reset}`); process.exit(1); }
  if (runWeb) ensureWebDeps();

  for (const [name, port] of [['API', API_PORT], ['Web', WEB_PORT]]) {
    if ((name === 'API' && !runApi) || (name === 'Web' && !runWeb)) continue;
    if (await isPortListening(port)) {
      console.error(`${c.red}[ERROR] Port ${port} is already in use (${name}). Run ${c.cyan}greyboard stop${c.red} first.${c.reset}`);
      process.exit(1);
    }
  }

  const sql = await isPortListening(1433);
  const mq = await isPortListening(5672);
  console.log(`${sql ? c.green + '✓' : c.yellow + '!'} SQL Server    ${sql ? 'reachable on :1433' : 'not on :1433 (LocalDB/Windows service may still work)'}${c.reset}`);
  console.log(`${mq ? c.green + '✓' : c.yellow + '!'} RabbitMQ      ${mq ? 'reachable on :5672' : 'not running (plagiarism/cheating consumers will log connection errors)'}${c.reset}\n`);

  // ----- Section 2: Launch (both at once) ---------------------------------
  const children = [];
  let live = false;           // false = startup phase (logs buffered), true = streaming
  const buffer = [];          // keep startup output so errors can be shown if boot fails
  const ready = { api: !runApi, web: !runWeb };

  const onLine = (svc, raw) => {
    if (!live) { buffer.push([svc, raw]); return; }
    const out = formatLine(svc, raw, verbose);
    if (out) console.log(out);
  };

  console.log(`${c.cyan}[1/2] Launching ${[runApi && 'API', runWeb && 'Web'].filter(Boolean).join(' and ')} simultaneously...${c.reset}`);
  const api = runApi ? spawnService('api', 'dotnet', ['run', '--project', API_PROJECT, '--launch-profile', 'http', '--no-launch-browser'], ROOT_DIR, onLine) : null;
  const web = runWeb ? spawnService('web', 'npx', ['ng', 'serve', '--port', String(WEB_PORT)], WEB_DIR, onLine) : null;
  [api, web].filter(Boolean).forEach((p) => children.push(p));

  let stopping = false;
  const stop = () => {
    if (stopping) return;
    stopping = true;
    console.log(`\n${c.yellow}Shutting down Greyboard...${c.reset}`);
    children.forEach(killTree);
    setTimeout(() => process.exit(0), 300);
  };
  process.on('SIGINT', stop);
  process.on('SIGTERM', stop);

  // ----- Section 3: Wait for readiness (parallel) -------------------------
  console.log(`${c.cyan}[2/2] Waiting for services to become ready...${c.reset}`);
  const t0 = Date.now();
  const fail = (name) => {
    console.log(`  ${c.red}✗ ${name} failed to start${c.reset}`);
    console.log(`\n${c.red}${c.bold}Startup failed. Last output:${c.reset}`);
    buffer.filter(([, raw]) => strip(raw).trim()).slice(-25).forEach(([svc, raw]) => { const o = formatLine(svc, raw, true); if (o) console.log(o); });
    children.forEach(killTree);
    process.exit(1);
  };
  const done = (name, ok, svc) => {
    if (!ok) return fail(name);
    ready[svc] = true;
    console.log(`  ${c.green}✓ ${name} ready${c.reset}  ${c.dim}${((Date.now() - t0) / 1000).toFixed(1)}s${c.reset}`);
  };
  const waits = [];
  if (api) waits.push(waitFor(API_PORT, 180000, api).then((ok) => done('API', ok, 'api')));
  if (web) waits.push(waitFor(WEB_PORT, 240000, web).then((ok) => done('Web', ok, 'web')));
  await Promise.all(waits);

  // ----- Section 4: Ready panel -------------------------------------------
  console.log(`
${c.green}${c.bold}╔════════════════════════════════════════════════════════════╗
║                      Greyboard is ready                    ║
╚════════════════════════════════════════════════════════════╝${c.reset}`);
  if (runWeb) console.log(`  ${c.bold}Frontend${c.reset}   ${c.cyan}http://localhost:${WEB_PORT}${c.reset}`);
  if (runApi) {
    console.log(`  ${c.bold}API${c.reset}        ${c.cyan}http://localhost:${API_PORT}${c.reset}`);
    console.log(`  ${c.bold}Swagger${c.reset}    ${c.cyan}http://localhost:${API_PORT}/swagger${c.reset}`);
    console.log(`  ${c.bold}Mobile${c.reset}     ${c.dim}emulator → http://10.0.2.2:${API_PORT}${c.reset}`);
  }
  console.log(`\n${c.gray}──────────────── Live logs (Ctrl+C to stop) ────────────────${c.reset}`);

  // ----- Section 5: Live logs (separated from startup) --------------------
  live = true;
  buffer.length = 0;

  children.forEach((ch) => ch.on('exit', (code) => {
    if (stopping) return;
    console.log(`${c.red}A service exited unexpectedly (code ${code}). Shutting down.${c.reset}`);
    stop();
  }));
}

async function cmdStop() {
  banner();
  console.log(`${c.yellow}Stopping Greyboard services...${c.reset}`);
  killPort(API_PORT);
  killPort(WEB_PORT);
  await sleep(500);
  console.log(`${c.green}✓ Ports ${API_PORT} and ${WEB_PORT} released.${c.reset}`);
}

async function cmdStatus() {
  banner();
  const rows = [
    ['API (.NET)', API_PORT, `http://localhost:${API_PORT}/swagger`],
    ['Web (Angular)', WEB_PORT, `http://localhost:${WEB_PORT}`],
    ['SQL Server', 1433, ''],
    ['RabbitMQ', 5672, ''],
  ];
  for (const [name, port, url] of rows) {
    const up = await isPortListening(port);
    console.log(`  ${name.padEnd(14)} :${String(port).padEnd(5)} ${up ? c.green + 'UP  ' : c.dim + 'down'}${c.reset} ${c.cyan}${up ? url : ''}${c.reset}`);
  }
}

async function cmdDoctor() {
  banner();
  console.log(`${c.bold}Diagnostics:${c.reset}\n`);
  console.log(`OS:        ${os.type()} ${os.release()} (${os.arch()})`);
  console.log(`Node.js:   ${process.version}`);
  const show = (label, v) => console.log(`${label.padEnd(10)} ${v ? c.green + v : c.red + 'Not found'}${c.reset}`);
  show('dotnet:', has('dotnet'));
  show('npm:', has('npm'));
  show('flutter:', has('flutter', ['--version']));
  console.log(`web deps:  ${existsSync(resolve(WEB_DIR, 'node_modules')) ? c.green + 'Installed' : c.yellow + 'Missing (installed on first run)'}${c.reset}`);
  console.log('');
  await cmdStatus();
}

function showHelp() {
  banner();
  console.log(`${c.bold}Usage:${c.reset} greyboard <command> [options]\n`);
  console.log(`${c.bold}Commands:${c.reset}`);
  console.log(`  ${c.cyan}run${c.reset}            Start API + Web in parallel (add ${c.dim}--verbose${c.reset} to show SQL/NuGet noise)`);
  console.log(`  ${c.cyan}api${c.reset}            Start only the .NET API`);
  console.log(`  ${c.cyan}web${c.reset}            Start only the Angular web app`);
  console.log(`  ${c.cyan}stop${c.reset}           Stop whatever is listening on ${API_PORT} / ${WEB_PORT}`);
  console.log(`  ${c.cyan}status${c.reset}         Show API / Web / SQL Server / RabbitMQ status`);
  console.log(`  ${c.cyan}doctor${c.reset}         Check prerequisites and ports`);
}

const [cmd, ...rest] = process.argv.slice(2);
switch (cmd) {
  case 'run': await cmdRun(rest); break;
  case 'api': await cmdRun(rest, 'api'); break;
  case 'web': await cmdRun(rest, 'web'); break;
  case 'stop': await cmdStop(); break;
  case 'status': await cmdStatus(); break;
  case 'doctor': await cmdDoctor(); break;
  default: showHelp();
}

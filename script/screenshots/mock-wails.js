// Screenshot-only stand-in for the Wails bridge of mssh 2.x: realistic,
// deterministic, made-up data. No real servers, accounts or addresses.
(function () {
  const listeners = {}
  const emit = (name, data) => (listeners[name] || []).slice().forEach((cb) => cb(data))
  const now = Math.floor(Date.now() / 1000)
  const nowMs = Date.now()
  const H = 3600, D = 86400
  const settings = () => window.__mockSettings || {}
  const lockedAtStart = () => !!settings().__locked

  // Deterministic noise, so every capture draws the same charts.
  let seed = 42
  const rand = () => ((seed = (seed * 16807) % 2147483647) / 2147483647)
  const wave = (i, base, amp, period = 40) => base + amp * Math.sin(i / period * Math.PI * 2) + (rand() - 0.5) * amp * 0.8

  const transcripts = {}
  window.runtime = new Proxy({
    EventsOnMultiple(name, cb) {
      (listeners[name] ||= []).push(cb)
      const sessionId = name.startsWith('session:output:') && name.slice('session:output:'.length)
      if (sessionId) {
        const text = transcripts[sessionId] || transcripts.default
        setTimeout(() => cb(text), 50)
      }
      return () => { listeners[name] = listeners[name].filter((x) => x !== cb) }
    },
    EventsEmit: emit,
    Environment: async () => ({platform: 'darwin', arch: 'arm64', buildType: 'production'}),
  }, {get: (t, k) => t[k] || (() => {})})

  const ws = (id, name, color, profile, region, source = 'cli') => ({
    id, name, color, awsProfile: profile, awsRegion: region, awsCredentialsSource: source,
    awsAccessKeyId: '', sortOrder: 0, createdAt: now - 90 * D, updatedAt: now - 3 * D,
  })
  const workspaces = [
    ws('w-prod', 'Acme Production', 'red', 'acme-prod', 'ap-southeast-1'),
    ws('w-data', 'Data Platform', 'violet', 'data-prod', 'eu-west-1', 'stored'),
    ws('w-stg', 'Acme Staging', 'amber', 'acme-staging', 'ap-southeast-1'),
    ws('w-home', 'Personal', 'teal', '', ''),
  ]
  const conn = (id, workspaceId, name, kind, target, username, extra = {}) => ({
    id, workspaceId, name, kind, target, port: kind === 'ssh' || kind === 'ssm-ssh' ? 22 : 0,
    username, authMethod: kind === 'ssm' || kind === 'ssh-config' ? '' : 'agent', keyPath: '',
    awsProfile: '', awsRegion: '', extra: '', color: '', sortOrder: 0,
    createdAt: now - 60 * D, updatedAt: now - 2 * D, lastUsedAt: 0, ...extra,
  })
  const connections = {
    'w-prod': [
      conn('c-api', 'w-prod', 'api-gateway', 'ssm-ssh', 'i-0a1b2c3d4e5f60718', 'ec2-user', {lastUsedAt: now - 120}),
      conn('c-pay', 'w-prod', 'payments-worker', 'ssm', 'i-0f9e8d7c6b5a40312', '', {lastUsedAt: now - 2 * H}),
      conn('c-bastion', 'w-prod', 'bastion', 'ssh', '203.0.113.10', 'deploy', {lastUsedAt: now - D}),
    ],
    'w-data': [
      conn('c-etl', 'w-data', 'etl-worker-01', 'ssm-ssh', 'i-0c4d5e6f7a8b9c0d1', 'ubuntu', {lastUsedAt: now - 40 * 60}),
      conn('c-warehouse', 'w-data', 'warehouse-proxy', 'ssh', '10.40.2.8', 'ubuntu', {lastUsedAt: now - 4 * D}),
    ],
    'w-stg': [
      conn('c-web', 'w-stg', 'web-staging', 'ssh', '10.20.1.15', 'ubuntu', {lastUsedAt: now - 3 * H}),
      conn('c-db', 'w-stg', 'db-staging', 'ssm-ssh', 'i-07c3e2a91b5d4f286', 'ec2-user', {lastUsedAt: now - 2 * D}),
    ],
    'w-home': [
      conn('c-lab', 'w-home', 'homelab', 'ssh-config', 'homelab', '', {lastUsedAt: now - 5 * H}),
      conn('c-vps', 'w-home', 'vps-singapore', 'ssh', '198.51.100.24', 'hai', {lastUsedAt: now - 6 * D}),
    ],
  }
  const allConnections = Object.values(connections).flat()

  const G = '\x1b[32m', B = '\x1b[1m', D0 = '\x1b[0m', C = '\x1b[36m', Y = '\x1b[33m', M = '\x1b[90m', R = '\x1b[31m'
  const prompt = `${G}[ec2-user@ip-10-0-3-41 ${B}~${D0}${G}]$${D0} `
  transcripts['s-api'] = [
    'Last login: Sat Dec 19 09:14:02 2026 from 10.0.1.12',
    '',
    `${prompt}systemctl status api-gateway --no-pager`,
    `${G}●${D0} api-gateway.service - Acme API gateway`,
    `     Loaded: loaded (/etc/systemd/system/api-gateway.service; ${G}enabled${D0})`,
    `     Active: ${G}${B}active (running)${D0} since Fri 2026-12-18 22:41:07 UTC; 10h ago`,
    '   Main PID: 2817 (node)',
    '      Tasks: 11 (limit: 4596)',
    '     Memory: 182.4M',
    '        CPU: 6min 12.884s',
    '',
    `${prompt}df -h /`,
    'Filesystem      Size  Used Avail Use% Mounted on',
    '/dev/nvme0n1p1   30G   21G  9.0G  70% /',
    '',
    `${prompt}tail -n 5 /var/log/api-gateway/access.log`,
    `${M}10.0.12.7${D0} - - [19/Dec/2026:09:31:02 +0000] "${C}GET /v1/orders/8812${D0}" ${G}200${D0} 1.9kB 12ms`,
    `${M}10.0.12.7${D0} - - [19/Dec/2026:09:31:03 +0000] "${C}POST /v1/payments${D0}" ${G}201${D0} 412B 48ms`,
    `${M}10.0.14.2${D0} - - [19/Dec/2026:09:31:03 +0000] "${C}GET /v1/health${D0}" ${G}200${D0} 18B 1ms`,
    `${M}10.0.12.9${D0} - - [19/Dec/2026:09:31:05 +0000] "${C}GET /v1/orders?page=2${D0}" ${G}200${D0} 7.4kB 22ms`,
    `${M}10.0.14.2${D0} - - [19/Dec/2026:09:31:06 +0000] "${C}PATCH /v1/orders/8812${D0}" ${Y}409${D0} 96B 9ms`,
    '',
    prompt,
  ].join('\r\n')
  const etlPrompt = `${G}ubuntu@etl-worker-01${D0}:${C}~${D0}$ `
  transcripts.default = [
    'Welcome to Ubuntu 24.04.1 LTS (GNU/Linux 6.8.0-1019-aws x86_64)',
    '',
    `${etlPrompt}uptime`,
    ' 09:42:11 up 23 days,  4:07,  1 user,  load average: 0.84, 0.71, 0.66',
    '',
    `${etlPrompt}ls ~/jobs`,
    `${C}daily-orders${D0}  ${C}hourly-events${D0}  ${C}backfill-2026-12${D0}  run.sh`,
    '',
    etlPrompt,
  ].join('\r\n')

  /* ---------------- Files ---------------- */
  const e = (dir, name, isDir, size, ago, extra = {}) => ({
    name, path: (dir === '/' ? '' : dir) + '/' + name, isDir, isLink: false, size,
    modifiedAt: now - ago, mode: isDir ? 'drwxr-xr-x' : '-rw-r--r--', ...extra,
  })
  const home = '/home/ec2-user'
  const fs = {
    [home]: [
      e(home, 'api-gateway', true, 0, 10 * H),
      e(home, 'logs', true, 0, 60, {isLink: true}),
      e(home, 'releases', true, 0, 2 * D),
      e(home, '.bashrc', false, 3771, 120 * D),
      e(home, 'config.yaml', false, 2148, 3 * D),
      e(home, 'deploy.sh', false, 1906, 9 * D, {mode: '-rwxr-xr-x'}),
      e(home, 'heap-2026-12-18.heapsnapshot', false, 214958080, 14 * H),
      e(home, 'release-2026.12.19.tar.gz', false, 48234496, 30),
    ],
  }
  const transfers = [
    {id: 't3', sessionId: 's-api', direction: 'download', name: 'heap-2026-12-18.heapsnapshot',
      source: home + '/heap-2026-12-18.heapsnapshot', destination: '/Users/demo/Downloads/heap-2026-12-18.heapsnapshot',
      done: 131072000, total: 214958080, state: 'running', message: '', startedAt: now - 20},
    {id: 't2', sessionId: 's-api', direction: 'upload', name: 'release-2026.12.19.tar.gz',
      source: '/Users/demo/build/release-2026.12.19.tar.gz', destination: home + '/release-2026.12.19.tar.gz',
      done: 48234496, total: 48234496, state: 'done', message: '', startedAt: now - 60},
    {id: 't1', sessionId: 's-api', direction: 'download', name: 'config.yaml',
      source: home + '/config.yaml', destination: '/Users/demo/Downloads/config.yaml',
      done: 2148, total: 2148, state: 'done', message: '', startedAt: now - 300},
  ]

  /* ---------------- Session history ---------------- */
  const byId = Object.fromEntries(allConnections.map((c) => [c.id, c]))
  const wsById = Object.fromEntries(workspaces.map((w) => [w.id, w]))
  const log = (n, connectionId, openedAgo, minutes, endReason, endMessage = '') => {
    const c = byId[connectionId], w = wsById[c.workspaceId]
    const opened = now - openedAgo
    return {
      id: 'log-' + n, connectionId, workspaceId: w.id, connectionName: c.name, workspaceName: w.name,
      kind: c.kind, target: c.target, username: c.username,
      awsProfile: c.kind.startsWith('ssm') ? w.awsProfile : '', awsRegion: c.kind.startsWith('ssm') ? w.awsRegion : '',
      awsCredentialsSource: c.kind.startsWith('ssm') ? w.awsCredentialsSource : '',
      openedAt: opened, closedAt: endReason ? opened + minutes * 60 : 0, endReason, endMessage, reconnectOf: '',
    }
  }
  const sessionLog = [
    log(1, 'c-api', 5 * 60, 0, ''),
    log(12, 'c-etl', 40 * 60, 0, ''),
    log(2, 'c-pay', 2 * H, 21, 'failed', 'Session expired'),
    log(3, 'c-lab', 5 * H, 47, 'closed'),
    log(4, 'c-web', 3 * H + 600, 12, 'ended'),
    log(5, 'c-bastion', D, 8, 'closed'),
    log(6, 'c-api', D + 2 * H, 95, 'closed'),
    log(7, 'c-db', 2 * D, 33, 'app-quit'),
    log(8, 'c-pay', 2 * D + 5 * H, 4, 'failed', 'Connection lost'),
    log(9, 'c-web', 3 * D, 61, 'closed'),
    log(10, 'c-vps', 6 * D, 15, 'ended'),
    log(11, 'c-bastion', 6 * D + 3 * H, 2, 'interrupted'),
  ]

  /* ---------------- Metrics ---------------- */
  const GiB = 1024 ** 3
  const recentPoints = (count, stepMs, cpuBase) => {
    seed = 7
    return Array.from({length: count}, (_, i) => ({
      at: nowMs - (count - i) * stepMs,
      cpu: Math.max(2, Math.min(97, wave(i, cpuBase, 14, 25))),
      memory: wave(i, 63, 3, 60),
      diskRoot: 70,
      received: Math.max(0, wave(i, 2.4e6, 1.2e6, 18)),
      sent: Math.max(0, wave(i, 0.9e6, 0.5e6, 22)),
      load1: Math.max(0.1, wave(i, 0.9, 0.35, 30)),
    }))
  }
  const sample = () => ({
    at: new Date(nowMs).toISOString(),
    cpuPercent: 34.2,
    corePercents: [41.5, 28.9, 37.2, 29.4],
    cores: 4,
    memoryTotalBytes: 8 * GiB,
    memoryUsedBytes: 5.1 * GiB,
    memoryCacheBytes: 1.6 * GiB,
    swapTotalBytes: 2 * GiB,
    swapUsedBytes: 0.12 * GiB,
    receivedPerSecond: 2.8e6,
    sentPerSecond: 1.1e6,
    load: [0.92, 0.81, 0.74],
    uptimeSeconds: 23 * D + 4 * H,
    disks: [
      {mount: '/', filesystem: '/dev/nvme0n1p1', totalBytes: 30 * GiB, usedBytes: 21 * GiB, availableBytes: 9 * GiB, inodesTotal: 1966080, inodesUsed: 412300},
      {mount: '/data', filesystem: '/dev/nvme1n1', totalBytes: 200 * GiB, usedBytes: 88 * GiB, availableBytes: 112 * GiB, inodesTotal: 13107200, inodesUsed: 902144},
      {mount: '/boot/efi', filesystem: '/dev/nvme0n1p15', totalBytes: 0.1 * GiB, usedBytes: 0.006 * GiB, availableBytes: 0.094 * GiB, inodesTotal: 0, inodesUsed: 0},
    ],
  })
  const metricsView = (connectionId) => {
    const points = recentPoints(300, 3000, 32)
    return {
      latest: {connectionId, state: 'live', message: '', sample: sample(), point: points.at(-1)},
      history: points,
    }
  }
  const processes = [
    {pid: 2817, user: 'ec2-user', cpuPercent: 18.4, memoryBytes: 182 * 1024 ** 2, command: 'node /srv/api-gateway/dist/server.js'},
    {pid: 1932, user: 'postgres', cpuPercent: 7.9, memoryBytes: 644 * 1024 ** 2, command: 'postgres: 16/main: writer process'},
    {pid: 2290, user: 'root', cpuPercent: 3.1, memoryBytes: 96 * 1024 ** 2, command: '/usr/bin/dockerd -H fd://'},
    {pid: 3104, user: 'www-data', cpuPercent: 2.2, memoryBytes: 38 * 1024 ** 2, command: 'nginx: worker process'},
    {pid: 1411, user: 'root', cpuPercent: 0.6, memoryBytes: 27 * 1024 ** 2, command: '/snap/amazon-ssm-agent/9881/amazon-ssm-agent'},
  ]
  const probe = (connectionId) => ({
    connectionId, state: 'ready', message: '', checkingUpdates: false, probedAt: new Date(nowMs - 4 * 60000).toISOString(),
    machine: {
      os: 'Ubuntu 24.04.1 LTS', osId: 'ubuntu', osVersion: '24.04', kernel: '6.8.0-1019-aws', architecture: 'x86_64',
      hostname: 'ip-10-0-3-41', cores: 4, cpuModel: 'Intel(R) Xeon(R) Platinum 8259CL CPU @ 2.50GHz',
      rebootRequired: true, instanceType: 't3.large',
      runtimes: [
        {name: 'Node.js', version: '22.12.0', path: '/home/ec2-user/.nvm/versions/node/v22.12.0/bin/node', manager: 'nvm'},
        {name: 'Ruby', version: '3.3.6', path: '/home/ec2-user/.rbenv/shims/ruby', manager: 'rbenv'},
        {name: 'Python', version: '3.12.3', path: '/usr/bin/python3', manager: 'system'},
        {name: 'Docker', version: '27.4.0', path: '/usr/bin/docker', manager: 'apt'},
      ],
    },
    updates: {manager: 'apt', count: 14, security: 3},
  })

  /* ---------------- Logs ---------------- */
  const source = (id, name, kind, target, position, extra = {}) => ({
    id, connectionId: 'c-api', name, kind, target, useSudo: false, highlight: true, position, createdAt: now - 10 * D, ...extra,
  })
  const logSources = [
    source('l-nginx', 'nginx error', 'file', '/var/log/nginx/error.log', 0, {useSudo: true}),
    source('l-api', 'api-gateway', 'systemd', 'api-gateway.service', 1),
    source('l-rails', 'Rails production', 'file', '/srv/shop/log/production.log', 2),
    source('l-worker', 'orders-worker', 'docker', 'orders-worker', 3),
  ]
  const L = (text, level = 'info', mark) => (mark ? {text, level, markStart: mark[0], markEnd: mark[1]} : {text, level})
  const logLines = [
    L('Dec 19 09:30:58 api-gateway[2817]: GET /v1/orders/8812 200 12ms'),
    L('Dec 19 09:30:59 api-gateway[2817]: POST /v1/payments 201 48ms'),
    L('Dec 19 09:31:01 api-gateway[2817]: GET /v1/health 200 1ms'),
    L('Dec 19 09:31:02 api-gateway[2817]: warn: upstream payments slow (812ms) — retrying once', 'warn'),
    L('Dec 19 09:31:02 api-gateway[2817]: GET /v1/orders?page=2 200 22ms'),
    L('Dec 19 09:31:03 api-gateway[2817]: error: ECONNRESET talking to payments:8443 (attempt 2/2)', 'err'),
    L('Dec 19 09:31:03 api-gateway[2817]: PATCH /v1/orders/8812 409 9ms'),
    L('Dec 19 09:31:04 api-gateway[2817]: GET /v1/customers/2210 200 17ms'),
    L('Dec 19 09:31:05 api-gateway[2817]: POST /v1/payments 201 51ms'),
    L('Dec 19 09:31:05 api-gateway[2817]: GET /v1/health 200 1ms'),
    L('Dec 19 09:31:06 api-gateway[2817]: warn: rate limit 80% for key k_live_…f02', 'warn'),
    L('Dec 19 09:31:07 api-gateway[2817]: GET /v1/orders/8813 200 11ms'),
    L('Dec 19 09:31:08 api-gateway[2817]: error: payment 77120 declined by issuer (code 51)', 'err'),
    L('Dec 19 09:31:08 api-gateway[2817]: GET /v1/products?limit=50 200 34ms'),
    L('Dec 19 09:31:09 api-gateway[2817]: POST /v1/orders 201 63ms'),
    L('Dec 19 09:31:10 api-gateway[2817]: GET /v1/health 200 1ms'),
    L('Dec 19 09:31:11 api-gateway[2817]: GET /v1/orders/8814 200 13ms'),
    L('Dec 19 09:31:12 api-gateway[2817]: PUT /v1/carts/551 200 19ms'),
    L('Dec 19 09:31:13 api-gateway[2817]: GET /v1/customers/2211 200 15ms'),
    L('Dec 19 09:31:14 api-gateway[2817]: POST /v1/payments 201 44ms'),
  ]
  const logsUpdate = (connectionId, sourceId = 'l-api') => ({
    connectionId, sourceId, run: 1, state: 'live', message: '', first: 0,
    lines: logLines, dropped: 0, perSecond: 4.2, errors: 2, warnings: 2,
  })

  /* ---------------- Docker ---------------- */
  const ctr = (id, name, image, state, status, ports, extra = {}) => ({
    id, name, image, state, status, health: '', exitCode: 0, ports, composeProject: 'shop', createdAt: now - 6 * D, ...extra,
  })
  const containers = [
    ctr('a1f3', 'shop-web-1', 'ghcr.io/acme/shop-web:2026.12.19', 'running', 'Up 3 hours (healthy)', '0.0.0.0:3000->3000/tcp', {health: 'healthy'}),
    ctr('b2e4', 'shop-sidekiq-1', 'ghcr.io/acme/shop-web:2026.12.19', 'running', 'Up 3 hours', ''),
    ctr('c3d5', 'shop-postgres-1', 'postgres:16-alpine', 'running', 'Up 6 days', '5432/tcp'),
    ctr('d4c6', 'shop-redis-1', 'redis:7.4-alpine', 'running', 'Up 6 days', '6379/tcp'),
    ctr('e5b7', 'orders-worker', 'ghcr.io/acme/orders-worker:1.8.2', 'restarting', 'Restarting (1) 12 seconds ago', '', {composeProject: '', exitCode: 1}),
    ctr('f6a8', 'nightly-report', 'ghcr.io/acme/reports:0.9.0', 'exited', 'Exited (0) 7 hours ago', '', {composeProject: ''}),
  ]
  const MiB = 1024 ** 2
  const stats = [
    {name: 'shop-web-1', cpuPercent: 12.4, memoryBytes: 412 * MiB, memoryLimit: 8 * GiB, memoryPercent: 5.0},
    {name: 'shop-sidekiq-1', cpuPercent: 6.8, memoryBytes: 298 * MiB, memoryLimit: 8 * GiB, memoryPercent: 3.6},
    {name: 'shop-postgres-1', cpuPercent: 3.1, memoryBytes: 188 * MiB, memoryLimit: 8 * GiB, memoryPercent: 2.3},
    {name: 'shop-redis-1', cpuPercent: 0.4, memoryBytes: 14 * MiB, memoryLimit: 8 * GiB, memoryPercent: 0.2},
    {name: 'orders-worker', cpuPercent: 0, memoryBytes: 0, memoryLimit: 8 * GiB, memoryPercent: 0},
  ]
  const dockerHistory = () => {
    seed = 99
    const out = {}
    for (const s of stats) {
      out[s.name] = Array.from({length: 40}, (_, i) => ({
        at: nowMs - (40 - i) * 5000,
        cpuPercent: Math.max(0, wave(i, s.cpuPercent, s.cpuPercent * 0.5 + 0.2, 12)),
        memoryBytes: s.memoryBytes,
      }))
    }
    return out
  }
  const dockerUpdate = (connectionId) => ({
    connectionId, state: 'ready', message: '', version: '27.4.0', containers, stats, measured: true,
    troubled: 1, watching: true, checkedAt: nowMs,
  })
  const containerView = (name) => ({
    details: {
      id: 'a1f3c9e2b7d4', name, image: containers.find((c) => c.name === name)?.image || 'ghcr.io/acme/shop-web:2026.12.19',
      state: 'running', exitCode: 0, oomKilled: false, createdAt: now - 6 * D, startedAt: now - 3 * H,
      restartPolicy: 'unless-stopped', restartCount: 2, networks: ['shop_default'],
      mounts: [
        {type: 'volume', source: 'shop_uploads', destination: '/rails/storage', readOnly: false},
        {type: 'bind', source: '/srv/shop/.env', destination: '/rails/.env', readOnly: true},
      ],
      ports: ['0.0.0.0:3000->3000/tcp'],
    },
    lines: [
      L('I, [2026-12-19T09:31:02] INFO -- : Started GET "/products" for 10.0.12.7'),
      L('I, [2026-12-19T09:31:02] INFO -- : Completed 200 OK in 31ms (Views: 18.2ms | ActiveRecord: 6.1ms)'),
      L('W, [2026-12-19T09:31:04] WARN -- : Slow query (412ms): SELECT "orders".* FROM "orders" WHERE …', 'warn'),
      L('I, [2026-12-19T09:31:05] INFO -- : Started POST "/checkout" for 10.0.12.9'),
      L('I, [2026-12-19T09:31:05] INFO -- : Completed 302 Found in 88ms'),
    ],
  })

  /* ---------------- App lock ---------------- */
  let lockState = {enabled: !!settings().__lockEnabled || lockedAtStart(), locked: lockedAtStart(), reason: lockedAtStart() ? 'idle' : '', retryAfter: 0}
  const slots = [
    {id: 'slot-pass', kind: 'passphrase', label: 'Passphrase', createdAt: now - 12 * D, lastUsedAt: now - 2 * H},
    {id: 'slot-rec', kind: 'recovery', label: 'Recovery code', createdAt: now - 12 * D, lastUsedAt: 0},
  ]

  let sessionCount = 0
  const App = {
    ListWorkspaces: async () => workspaces,
    GetWorkspace: async (id) => wsById[id],
    ListConnections: async (id) => connections[id] || [],
    GetConnection: async (id) => byId[id],
    OpenSessions: async () => [{sessionId: 's-pay', connectionId: 'c-pay'}],
    GetAllSettings: async () => Object.fromEntries(Object.entries(settings()).filter(([k]) => !k.startsWith('__'))),
    SetSetting: async () => null,
    ListTransfers: async () => transfers,
    ListSessionLog: async (filter) => sessionLog.filter((row) => !filter || !filter.from || row.openedAt >= filter.from),
    HasConnectionPassword: async () => false,
    HasWorkspaceAWSSecret: async (id) => id === 'w-data',
    CheckSSMTools: async () => null,
    ResolveAWSForConnection: async () => ({profile: 'acme-prod', region: 'ap-southeast-1', profileFrom: 'workspace', regionFrom: 'workspace'}),
    ParseSSHCommand: async () => ({username: 'deploy', target: '203.0.113.42', port: 22, keyPath: ''}),
    async ConnectSession(connectionId) {
      sessionCount++
      const id = connectionId === 'c-api' ? 's-api' : 's-' + connectionId + '-' + sessionCount
      setTimeout(() => emit('session:status', {sessionId: id, connectionId, state: 'connected', message: ''}), 10)
      return id
    },
    async ListRemoteDirectory(sessionId, dir) {
      const path = dir === '' ? home : dir
      if (!fs[path]) throw 'list ' + path + ': file does not exist'
      const entries = fs[path].slice().sort((a, b) => (b.isDir - a.isDir) || a.name.toLowerCase().localeCompare(b.name.toLowerCase()))
      return {path, parent: path.slice(0, path.lastIndexOf('/')) || '/', entries}
    },
    MetricsOf: async (id) => metricsView(id),
    MetricsHistory: async (id, minutes) => recentPoints(Math.min(minutes, 360), 60000, 30),
    DiskForecast: async () => ({daysUntilFull: 23}),
    TopProcesses: async () => processes,
    ProbeOf: async (id) => probe(id),
    ListLogSources: async () => logSources,
    LogsOf: async (id) => logsUpdate(id),
    FollowLogSource: async (id, sourceId) => logsUpdate(id, sourceId),
    LogSourceCommand: async (input) => input.kind === 'systemd'
      ? `journalctl -fu ${input.target} --no-pager -n 200`
      : input.kind === 'docker' ? `docker logs -f --tail 200 ${input.target}`
        : `${input.useSudo ? 'sudo -n ' : ''}tail -F -n 200 ${input.target}`,
    PreviewLogSource: async () => ({state: 'ready', message: '', lines: [
      L('2026/12/19 09:30:41 [error] 3104#3104: *8812 upstream timed out (110: Connection timed out) while reading response header', 'err'),
      L('2026/12/19 09:30:52 [warn] 3104#3104: *8840 an upstream response is buffered to a temporary file', 'warn'),
      L('2026/12/19 09:31:03 [error] 3104#3104: *8851 connect() failed (111: Connection refused) while connecting to upstream', 'err'),
    ]}),
    DockerOf: async (id) => ({latest: dockerUpdate(id), history: dockerHistory()}),
    WatchDocker: async (id) => { setTimeout(() => emit('docker:' + id, dockerUpdate(id)), 30) },
    ContainerDetails: async (id, name) => containerView(name),
    LockState: async () => lockState,
    LockSlots: async () => slots,
    async LockApp() { lockState = {...lockState, locked: true, reason: 'manual'}; emit('applock:changed', lockState); return lockState },
    async UnlockApp() { lockState = {...lockState, locked: false, reason: ''}; emit('applock:changed', lockState); return lockState },
    StartAppLock: async () => 'K7QD-M2XR-9FTB-H4NW-PE8C-3JVA-6YGS-LU5Z',
    NewRecoveryCode: async () => 'K7QD-M2XR-9FTB-H4NW-PE8C-3JVA-6YGS-LU5Z',
  }
  window.go = {main: {App: new Proxy(App, {get: (t, k) => t[k] || (async () => null)})}}
})()

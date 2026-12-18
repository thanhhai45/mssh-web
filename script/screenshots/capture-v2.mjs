// Captures mssh 2.x screens from the real frontend running against the fake
// bridge (mock-wails.js), for the Features page and the demo video.
//
//   ./serve.sh &            # mssh frontend + fake bridge on :5192
//   node capture-v2.mjs     # every scene; `node capture-v2.mjs docker` for one group
//
// WebP for the site goes to app/assets/images/features/<group>/, and a PNG copy
// of each goes to $PNG_OUT (default tmp/shots) for the video.
import fs from 'node:fs'
import puppeteer from 'puppeteer'

const BASE = 'http://localhost:5192'
const here = new URL('.', import.meta.url).pathname
const WEB = process.env.WEB_SHOTS ?? `${here}../../app/assets/images/features`
const PNG = process.env.PNG_OUT ?? `${here}../../tmp/shots`
const only = process.argv[2]
const W = 1440, HGT = 900
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))

const browser = await puppeteer.launch({headless: true})

async function newPage({theme = 'dark', settings = {}, width = W, height = HGT} = {}) {
  const page = await browser.newPage()
  await page.setViewport({width, height, deviceScaleFactor: 1.5})
  await page.emulateMediaFeatures([{name: 'prefers-color-scheme', value: theme}])
  page.on('pageerror', (e) => console.log('  page error:', e.message))
  await page.evaluateOnNewDocument((theme, settings) => {
    localStorage.setItem('mssh-ui-theme', theme)
    window.__mockSettings = settings
  }, theme, settings)
  return page
}

async function save(page, group, name, {clip} = {}) {
  await sleep(700)
  fs.mkdirSync(`${WEB}/${group}`, {recursive: true})
  fs.mkdirSync(`${PNG}/${group}`, {recursive: true})
  const opts = {clip, captureBeyondViewport: false}
  await page.screenshot({...opts, path: `${WEB}/${group}/${name}.webp`, type: 'webp', quality: 86})
  await page.screenshot({...opts, path: `${PNG}/${group}/${name}.png`, type: 'png'})
  console.log('saved', `${group}/${name}`)
}

const meta = async (page, key) => {
  await page.keyboard.down('Meta'); await page.keyboard.press(key); await page.keyboard.up('Meta')
}

async function clickText(page, selector, text) {
  const handle = await page.waitForFunction((selector, text) =>
    [...document.querySelectorAll(selector)].find((el) => el.innerText.trim().includes(text)), {timeout: 8000}, selector, text)
  await handle.asElement().click()
}

async function fill(page, selector, value) {
  await page.waitForSelector(selector)
  await page.click(selector, {clickCount: 3})
  await page.type(selector, value, {delay: 8})
}

async function dialogClip(page, margin = 48) {
  const box = await (await page.$('[role="dialog"], [role="alertdialog"]')).boundingBox()
  const x = Math.max(0, box.x - margin), y = Math.max(0, box.y - margin)
  return {x, y, width: Math.min(W - x, box.width + 2 * margin), height: Math.min(HGT - y, box.height + 2 * margin)}
}

async function connected(page, path = '/workspaces/w-prod/servers/c-api') {
  await page.goto(`${BASE}${path}`, {waitUntil: 'networkidle0'})
  const [button] = await page.$$('xpath/.//button[normalize-space()="Connect"]')
  await button.click()
  await sleep(1500)
  await page.mouse.move(0, 0)
}

async function tab(page, label) {
  await clickText(page, 'a, button', label)
  await sleep(1300)
  await page.mouse.move(0, 0)
}

const scenes = {
  async workspaces() {
    const page = await newPage()
    await page.goto(`${BASE}/`, {waitUntil: 'networkidle0'})
    await save(page, 'workspaces', '01-home')
    await clickText(page, 'main button', 'New workspace')
    await fill(page, '#workspace-name', 'Customer Alpha')
    await page.click('button[aria-label="blue"]').catch(() => {})
    await fill(page, '#aws-profile', 'alpha-prod')
    await fill(page, '#aws-region', 'us-east-1')
    await page.click('#workspace-name')
    await save(page, 'workspaces', '02-new-workspace', {clip: await dialogClip(page)})
    await page.keyboard.press('Escape'); await sleep(400)
    await meta(page, 'p'); await sleep(400)
    await page.keyboard.type('stag', {delay: 40})
    await save(page, 'workspaces', '03-palette')
    await page.keyboard.press('Escape')
    await connected(page)
    await meta(page, 'b'); await sleep(500)
    await save(page, 'workspaces', '04-sidebar-hidden')
  },

  async connections() {
    const page = await newPage({height: 1240})
    await page.goto(`${BASE}/workspaces/w-prod/servers/c-bastion`, {waitUntil: 'networkidle0'})
    const kinds = [
      ['01-system-ssh', 'System SSH', async () => { await fill(page, '#conn-name', 'homelab'); await fill(page, '#conn-target', 'homelab') }],
      ['02-direct-ssh', 'Direct SSH', async () => { await fill(page, '#conn-name', 'vps-tokyo'); await fill(page, '#conn-target', '198.51.100.77'); await fill(page, '#conn-username', 'deploy') }],
      ['03-aws-ssm', 'AWS SSM', async () => { await fill(page, '#conn-name', 'billing-cron'); await fill(page, '#conn-target', 'i-0d2e4f6a8b0c1e3f5') }],
      ['04-ssh-over-ssm', 'SSH over SSM', async () => {
        await fill(page, '#conn-name', 'reporting-db'); await fill(page, '#conn-target', 'i-0b7f3a1c9d2e45f60'); await fill(page, '#conn-username', 'ec2-user')
        await page.click('label[for="auth-key"]').catch(() => {}); await fill(page, '#conn-keypath', '~/.ssh/acme-prod-ed25519').catch(() => {})
      }],
    ]
    for (const [name, label, fillIn] of kinds) {
      await clickText(page, 'button', 'New connection')
      await sleep(400)
      await clickText(page, '[role="dialog"] button', label)
      await fillIn().catch((e) => console.log('  fill', name, e.message))
      await page.click('#conn-name')
            const box = await (await page.$('[role="dialog"]')).boundingBox()
      const clip = {x: Math.max(0, box.x - 40), y: Math.max(0, box.y - 40), width: box.width + 80, height: Math.min(1240 - Math.max(0, box.y - 40), box.height + 80)}
      await save(page, 'connections', name, {clip})
      await page.keyboard.press('Escape'); await sleep(500)
    }
  },

  async terminal() {
    const page = await newPage()
    await connected(page)
    await save(page, 'terminal', '01-terminal')
    await meta(page, 'f'); await sleep(300)
    await page.keyboard.type('orders', {delay: 30}); await sleep(500)
    await save(page, 'terminal', '02-find')
    await page.keyboard.press('Escape')
    const dracula = await newPage({settings: {'terminal.theme': 'dracula', 'terminal.fontSize': '15'}})
    await connected(dracula)
    await save(dracula, 'terminal', '03-dracula')
    const light = await newPage({theme: 'light', settings: {'terminal.theme': 'auto'}})
    await connected(light)
    await save(light, 'terminal', '04-light')
    const themes = await newPage()
    await themes.goto(`${BASE}/themes`, {waitUntil: 'networkidle0'})
    await clickText(themes, 'main button', 'Tokyo Night').catch(() => {})
    await themes.mouse.move(0, 0)
    await save(themes, 'terminal', '05-themes')
  },

  async server() {
    const page = await newPage()
    await connected(page)
    await save(page, 'server', '01-metrics-bar', {clip: {x: 256, y: 560, width: W - 256, height: 340}})
    await tab(page, 'Server')
    await save(page, 'server', '02-server')
    await clickText(page, '[aria-label="Time range"] button', '6h'); await sleep(900)
    await save(page, 'server', '03-six-hours', {clip: {x: 256, y: 150, width: W - 256, height: 340}})
    await page.evaluate(() => { const m = document.querySelector('main') || document.scrollingElement; [...document.querySelectorAll('*')].filter((el) => el.scrollHeight > el.clientHeight + 50 && getComputedStyle(el).overflowY.match(/auto|scroll/)).forEach((el) => el.scrollTo(0, el.scrollHeight)); m.scrollTo?.(0, 99999) })
    await sleep(600)
    await save(page, 'server', '04-processes-runtimes')
  },

  async logs() {
    const page = await newPage()
    await connected(page)
    await tab(page, 'Logs')
    await save(page, 'logs', '01-follow')
    await clickText(page, '[aria-label="Level"] button', 'Err').catch(async () => clickText(page, '[aria-label="Level"] button', 'Error'))
    await sleep(500)
    await save(page, 'logs', '02-errors-only')
    await clickText(page, '[aria-label="Level"] button', 'All').catch(() => {})
    await fill(page, 'input[aria-label="Filter lines"]', 'payments')
    await save(page, 'logs', '03-filter')
    await clickText(page, 'button', 'Add log source')
    await sleep(500)
    await clickText(page, '[role="dialog"] button', 'nginx error').catch(() => clickText(page, '[role="dialog"] button', 'nginx'))
    await sleep(1200)
    await save(page, 'logs', '04-add-source', {clip: await dialogClip(page, 32)})
  },

  async docker() {
    const page = await newPage()
    await connected(page)
    await tab(page, 'Docker')
    await save(page, 'docker', '01-containers')
    await clickText(page, 'tr', 'shop-web-1')
    await sleep(1200)
    await save(page, 'docker', '02-details')
    await clickText(page, 'button', 'Restart').catch(() => {})
    await sleep(600)
    if (await page.$('[role="alertdialog"]')) await save(page, 'docker', '03-confirm', {clip: await dialogClip(page, 40)})
    await page.keyboard.press('Escape'); await sleep(400)
    await clickText(page, 'tr', 'orders-worker'); await sleep(1200)
    await save(page, 'docker', '04-restarting')
  },

  async files() {
    const page = await newPage()
    await connected(page)
    await meta(page, 'e')
    await page.waitForFunction(() => document.body.innerText.includes('heap-2026-12-18.heapsnapshot'))
    await save(page, 'files', '01-drawer')
    await clickText(page, 'button', 'New file'); await sleep(300)
    await page.type('input[aria-label="New file name"]', 'maintenance.flag', {delay: 20})
    await save(page, 'files', '02-new-file')
    await page.keyboard.press('Escape'); await sleep(300)
  },

  async history() {
    const page = await newPage({width: 1600, height: 1000})
    await page.goto(`${BASE}/history`, {waitUntil: 'networkidle0'})
    await page.waitForFunction(() => document.body.innerText.includes('payments-worker'))
    await page.mouse.move(0, 0)
    await save(page, 'history', '01-history')
  },

  async security() {
    const off = await newPage()
    await off.goto(`${BASE}/security`, {waitUntil: 'networkidle0'})
    await save(off, 'security', '01-off')
    await clickText(off, 'button', 'Turn on app lock'); await sleep(400)
    await fill(off, '#lock-passphrase', 'correct horse battery staple')
    await fill(off, '#lock-passphrase-again', 'correct horse battery staple')
    await save(off, 'security', '02-turn-on', {clip: await dialogClip(off)})
    await clickText(off, '[role="dialog"] button', 'Continue').catch(() => clickText(off, '[role="dialog"] button[type="submit"]', ''))
    await sleep(1200)
    await save(off, 'security', '03-recovery-code', {clip: await dialogClip(off)})
    const on = await newPage({settings: {__lockEnabled: true, 'lock.idleMinutes': '15'}})
    await on.goto(`${BASE}/security`, {waitUntil: 'networkidle0'})
    await save(on, 'security', '04-on')
    const locked = await newPage({settings: {__locked: true}})
    await locked.goto(`${BASE}/workspaces/w-prod/servers/c-api`, {waitUntil: 'networkidle0'})
    await sleep(800)
    await save(locked, 'security', '05-lock-screen')
  },
}

for (const [name, scene] of Object.entries(scenes)) {
  if (only && only !== name) continue
  try { await scene() } catch (error) { console.log('FAILED', name, error.message) }
}
await browser.close()

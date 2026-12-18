// Full-page screenshots of the site, for review: node site-shot.mjs /releases [width]
import puppeteer from 'puppeteer'
const [, , ...args] = process.argv
const width = Number(process.env.W || 1440)
const out = process.env.OUT || '/private/tmp/claude-501/s/285213390136/scratchpad/site'
const b = await puppeteer.launch({headless: true})
for (const path of args) {
  const p = await b.newPage()
  await p.setViewport({width, height: 900, deviceScaleFactor: 1})
  p.on('pageerror', (e) => console.log('ERR', path, e.message))
  p.on('console', (m) => m.type() === 'error' && console.log('CONSOLE', path, m.text()))
  if (process.env.AUTH) await p.authenticate({username: 'admin', password: process.env.AUTH})
  await p.goto('http://localhost:3000' + path, {waitUntil: 'networkidle0'})
  await new Promise((r) => setTimeout(r, 500))
  const name = (path.replace(/\W+/g, '-') || 'home').replace(/^-|-$/g, '') || 'home'
  await p.screenshot({path: `${out}-${name}-${width}.png`, fullPage: true})
  const overflow = await p.evaluate(() => document.documentElement.scrollWidth > window.innerWidth)
  console.log('shot', path, overflow ? 'HORIZONTAL OVERFLOW' : '')
}
await b.close()

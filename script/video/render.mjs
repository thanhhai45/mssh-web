// Renders scene.html frame by frame into an H.264 video with the narration.
//   node render.mjs TIMELINE_DIR OUT.mp4 [--snap 5,20,40]  (snap: PNG stills only, for checking)
import {spawn} from 'node:child_process'
import fs from 'node:fs'
import puppeteer from '../screenshots/node_modules/puppeteer/lib/esm/puppeteer/puppeteer.js'

const [dir, out, flag, list] = process.argv.slice(2)
const FFMPEG = process.env.FFMPEG
const FPS = 30
const timeline = JSON.parse(fs.readFileSync(`${dir}/timeline.json`, 'utf8'))
const here = new URL('.', import.meta.url).pathname

const browser = await puppeteer.launch({headless: true, args: ['--allow-file-access-from-files']})
const page = await browser.newPage()
await page.setViewport({width: 1920, height: 1080, deviceScaleFactor: 1})
await page.goto(`file://${here}scene.html`)
await page.evaluate((t) => build(t), timeline)
await page.evaluate(async () => { await document.fonts.ready; await Promise.all([...document.images].map((i) => i.decode().catch(() => {}))) })

const problems = new Set()
async function frame(t) {
  const issues = await page.evaluate((t) => { render(t); return check() }, t)
  issues.forEach((p) => problems.add(`${t.toFixed(1)}s ${p}`))
}

if (flag === '--snap') {
  for (const s of list.split(',').map(Number)) {
    await frame(s)
    await page.screenshot({path: `${dir}/snap-${String(s).padStart(5, '0')}.png`})
  }
} else {
  const ff = spawn(FFMPEG, ['-y', '-loglevel', 'error', '-f', 'image2pipe', '-framerate', String(FPS), '-i', '-',
    '-i', `${dir}/narration.m4a`, '-c:v', 'libx264', '-preset', 'slow', '-crf', '20', '-pix_fmt', 'yuv420p',
    '-c:a', 'copy', '-shortest', '-movflags', '+faststart', out], {stdio: ['pipe', 'inherit', 'inherit']})
  const frames = Math.ceil(timeline.duration * FPS)
  for (let i = 0; i < frames; i++) {
    await frame(i / FPS)
    const jpg = await page.screenshot({type: 'jpeg', quality: 92})
    if (!ff.stdin.write(jpg)) await new Promise((r) => ff.stdin.once('drain', r))
    if (i % 300 === 0) console.log(`${(i / FPS).toFixed(0)}s / ${timeline.duration.toFixed(0)}s`)
  }
  ff.stdin.end()
  await new Promise((r) => ff.on('close', r))
}
await browser.close()
if (problems.size) { console.log('LAYOUT PROBLEMS:'); [...problems].slice(0, 40).forEach((p) => console.log(' ', p)); process.exitCode = 1 }
else console.log('layout check: everything inside the safe area')

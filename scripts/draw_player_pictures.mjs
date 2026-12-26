// Draws the picture each Identikit challenge shows when shared, in public/identikit/figure/.
import { mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { chromium } from '@playwright/test'
import challenges from '../src/players/challenges.json' with { type: 'json' }

// The pictures are set in the Mac's own font.
if (process.platform !== 'darwin') throw new Error('le figure si disegnano solo su un Mac')

const repo = join(import.meta.dirname, '..')
const folder = join(repo, 'public/identikit/figure')
const icon = readFileSync(join(repo, 'ios/MissingXI/Assets.xcassets/AppIcon.appiconset/AppIcon.png')).toString('base64')
const drawn = ['role', 'season', 'appearances', 'starts', 'goals', 'penalties_scored', 'assists', 'yellow_cards', 'red_cards']

const style = `
* { box-sizing: border-box; }
body { margin: 0; }
.pic { position: relative; width: 400px; height: 210px; padding: 18px 20px; color: #c9d5e6; background: #112238; font: 14px/1.15 BlinkMacSystemFont, sans-serif; }
.t { display: flex; justify-content: space-between; align-items: baseline; font-size: 16px; }
strong { color: white; font-size: 28px; font-weight: 800; letter-spacing: -.035em; line-height: 1.08; }
.g { display: grid; grid-template-columns: repeat(3, auto); justify-content: space-between; gap: 12px 0; width: 226px; margin-top: 14px; white-space: nowrap; }
.g b { display: block; color: white; font-size: 42px; font-weight: 800; letter-spacing: -.045em; line-height: 1; }
.c { display: grid; grid-template-columns: auto auto; justify-content: start; justify-items: center; gap: 0 7.6px; }
i { display: grid; place-items: center; width: 28.5px; height: 36px; margin: 2px 0 4px; border-radius: 4px; color: #112238; background: #ffcf33; font-size: 23.5px; font-style: normal; font-weight: 800; line-height: 1; }
i + i { color: white; background: #ce2b37; }
.d { font-size: 19.3px; }
.gol { position: absolute; top: 66px; right: 20px; width: 118px; }
.q { position: absolute; top: 134px; right: 20px; color: white; font-size: 44px; font-weight: 800; letter-spacing: -.04em; line-height: 1; }
`

const card = count => `<i${count >= 10 ? ' class="d"' : ''}>${count}</i>`

const picture = challenge => `<!doctype html>
<html lang="it">
<meta charset="UTF-8">
<style>${style}</style>
<div class="pic">
  <div class="t"><strong>${challenge.role[0].toUpperCase() + challenge.role.slice(1)}</strong><span>Stagione ${challenge.season}</span></div>
  <div class="g">
    <div><b>${challenge.appearances}</b>presenze</div>
    <div><b>${challenge.starts}</b>da titolare</div>
    <div class="c">${card(challenge.yellow_cards)}${card(challenge.red_cards)}<span>gialli</span><span>rossi</span></div>
    <div><b>${challenge.goals}</b>gol</div>
    <div><b>${challenge.penalties_scored}</b>su rigore</div>
    <div><b>${challenge.assists}</b>assist</div>
  </div>
  <!-- The three tiles cut out of the app icon, which has the same background as the picture. -->
  <svg class="gol" viewBox="56 332 910 320"><image width="1024" height="1024" href="data:image/png;base64,${icon}"/></svg>
  <div class="q">Chi è?</div>
</div>
</html>`

const browser = await chromium.launch({ channel: 'chrome' })
const page = await browser.newPage({ viewport: { width: 400, height: 210 }, deviceScaleFactor: 3 })

// All of them are checked before the old pictures are touched.
for (const [key, challenge] of Object.entries(challenges)) {
  await page.setContent(picture(challenge))
  const fits = await page.evaluate(() => {
    const box = selector => document.querySelector(selector).getBoundingClientRect()
    const numbers = [...document.querySelectorAll('.g *')].map(element => element.getBoundingClientRect())
    return box('.t').height <= 36
      && numbers.every(number => number.right <= box('.gol').left - 8 && number.bottom <= 200)
      && document.documentElement.scrollWidth <= 400
  })
  if (!fits) throw new Error(`${key}: la figura non ci sta, nessuna figura è stata scritta`)
}

rmSync(folder, { recursive: true, force: true })
mkdirSync(folder, { recursive: true })
for (const challenge of Object.values(challenges)) {
  await page.setContent(picture(challenge))
  await page.screenshot({ path: join(folder, `${challenge.player_id}-${challenge.season}.png`) })
}
await browser.close()

// Written last: after an interruption the tests see that the pictures are behind.
const values = Object.fromEntries(Object.entries(challenges).map(([key, challenge]) => [key, drawn.map(field => challenge[field])]))
writeFileSync(join(repo, 'src/players/pictures.json'), `${JSON.stringify(values, null, 2)}\n`)
console.log(`${Object.keys(values).length} figure disegnate.`)

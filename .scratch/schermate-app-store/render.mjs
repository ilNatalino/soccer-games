// Renders schermate.html into the App Store PNGs (1206×2622, iPhone 6.3").
// Run from the repository root: node .scratch/schermate-app-store/render.mjs
import { chromium } from '@playwright/test';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const dir = dirname(fileURLToPath(import.meta.url));
// The Mac's own Chrome, so no Playwright browser download is needed.
const browser = await chromium.launch({ channel: 'chrome' });
const page = await browser.newPage({ viewport: { width: 1206, height: 2622 }, deviceScaleFactor: 1 });
await page.goto('file://' + join(dir, 'schermate.html'));
await page.evaluate(() => document.fonts.ready);
for (const n of [1, 2, 3, 4, 5, 6, 7, 8]) {
  await page.locator(`#s${n}`).screenshot({ path: join(dir, `app-store-${n}.png`) });
}
await browser.close();

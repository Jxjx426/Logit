// Run against the packaged /logit/ release using Playwright and synthetic records.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const http = require('node:http');
const path = require('node:path');
const { chromium, webkit, devices } = require(process.env.LOGIT_QA_PLAYWRIGHT || 'playwright');

const root = path.resolve(__dirname, '../build/pwa');
const prefix = '/logit/';
const mime = {
  '.html': 'text/html', '.js': 'application/javascript', '.json': 'application/json',
  '.wasm': 'application/wasm', '.png': 'image/png', '.ttf': 'font/ttf', '.otf': 'font/otf',
};
const server = http.createServer((req, res) => {
  const url = new URL(req.url, 'http://localhost');
  const file = path.resolve(root, url.pathname.slice(prefix.length) || 'index.html');
  if (!url.pathname.startsWith(prefix) || !file.startsWith(root + path.sep) ||
      !fs.existsSync(file) || !fs.statSync(file).isFile()) {
    res.writeHead(404).end();
    return;
  }
  res.setHeader('Content-Type', mime[path.extname(file)] || 'application/octet-stream');
  fs.createReadStream(file).pipe(res);
});

function fixture() {
  const tables = {transactions: [], calorie_records: []};
  for (let i = 0; i < 147; i++) {
    tables.transactions.push({id: 'f-' + i, title: 'Synthetic 🍋 ' + i,
      category: i % 2 ? 'FOOD' : 'OLD_CATEGORY', amount: i + 0.125,
      date: '2024-02-29T12:30:00.123456+08:00'});
  }
  for (let i = 0; i < 158; i++) {
    tables.calorie_records.push({id: 'c-' + i, date: '2024-02-29T00:00:00.000',
      breakfast: i, lunch: 10.375, dinner: 20.0, snack: 0, total: i + 35.125,
      weight: i % 2 ? 70.125 : null});
  }
  return {format: 'logit-pwa-import', formatVersion: 1, sourceDatabaseVersion: 3, tables};
}

async function readStored(page) {
  return page.evaluate(() => new Promise((resolve, reject) => {
    const req = indexedDB.open('logit-web');
    req.onerror = () => reject(req.error);
    req.onsuccess = () => {
      const db = req.result;
      const names = ['transactions', 'calorie_records'];
      const tx = db.transaction(names, 'readonly');
      const result = {};
      for (const name of names) {
        const request = tx.objectStore(name).getAll();
        request.onsuccess = () => { result[name] = request.result; };
      }
      tx.oncomplete = () => { db.close(); resolve(result); };
      tx.onabort = () => { db.close(); reject(tx.error); };
    };
  }));
}

async function compare(page, expected) {
  const actual = await readStored(page);
  const order = (a, b) => a.id.localeCompare(b.id);
  for (const name of Object.keys(expected)) {
    assert.deepEqual(actual[name].sort(order), [...expected[name]].sort(order));
  }
}

async function enableControls(page) {
  await page.locator('input[type=file]').waitFor({state: 'attached', timeout: 90000});
  const placeholder = page.locator('flt-semantics-placeholder');
  if (await placeholder.count()) {
    await placeholder.evaluate(el => {
      const box = el.getBoundingClientRect();
      el.dispatchEvent(new MouseEvent('click', {bubbles: true,
        clientX: box.left + box.width / 2, clientY: box.top + box.height / 2}));
    });
  }
  await page.getByRole('button', {name: /Import JSON/}).waitFor({timeout: 15000});
}

async function choose(page, contents) {
  const chooser = page.waitForEvent('filechooser');
  await page.getByRole('button', {name: /Import JSON/}).click();
  await (await chooser).setFiles({name: 'synthetic.json', mimeType: 'application/json',
    buffer: Buffer.from(JSON.stringify(contents))});
}

async function accept(page) {
  await page.getByRole('button', {name: 'Import', exact: true}).click();
}

async function run(engine, url) {
  const browser = engine === 'webkit'
    ? await webkit.launch()
    : await chromium.launch({channel: 'chrome', args: ['--enable-unsafe-swiftshader']});
  let page;
  try {
    const context = await browser.newContext({...devices['iPhone 13'], locale: 'en-US'});
    const external = new Set();
    context.on('request', request => {
      if (/^https?:/.test(request.url()) && new URL(request.url()).origin !== new URL(url).origin) {
        external.add(new URL(request.url()).origin);
      }
    });
    page = await context.newPage();
    page.on('pageerror', error => console.error(engine, error.message));
    await page.goto(url);
    await enableControls(page);
    await page.waitForFunction(() => navigator.serviceWorker.controller !== null);
    const data = fixture();
    await choose(page, data);
    await page.getByRole('button', {name:'Cancel', exact:true}).click();
    await compare(page, {transactions: [], calorie_records: []});

    await choose(page, data);
    await accept(page);
    await page.getByText(/305 added/).first().waitFor();
    await compare(page, data.tables);
    await choose(page, data);
    await accept(page);
    await page.getByText(/305 already saved/).first().waitFor();

    const conflict = structuredClone(data);
    conflict.tables.transactions[0].id = 'new-but-must-roll-back';
    conflict.tables.calorie_records.at(-1).weight = 99;
    await choose(page, conflict);
    await accept(page);
    await page.getByText(/No records were changed/).first().waitFor();
    await compare(page, data.tables);

    await choose(page, {...data, formatVersion: 99});
    await page.getByText(/Choose a Logit v1 import/).first().waitFor();
    await compare(page, data.tables);
    await context.setOffline(true);
    await page.close();
    page = await context.newPage();
    await page.goto(url);
    await enableControls(page);
    await compare(page, data.tables);
    const screenshots = path.resolve(__dirname, '../build/pwa-qa');
    if (process.env.LOGIT_QA_SCREENSHOTS) {
      fs.mkdirSync(screenshots, {recursive: true});
      await page.screenshot({path: path.join(screenshots, engine + '-finance.png')});
    }
    const calories = page.getByRole('button', {name: /^Calories\b/});
    await calories.click();
    await page.getByRole('textbox').first().waitFor();
    if (process.env.LOGIT_QA_SCREENSHOTS) {
      await page.screenshot({path: path.join(screenshots, engine + '-calories.png')});
    }
    await page.getByRole('textbox').first().click();
    await page.keyboard.type('12.375');
    await page.getByRole('button', {name: "Save today's intake"}).click();
    await page.getByText(/Saved!/).first().waitFor();
    const updated = await readStored(page);
    const added = updated.calorie_records.filter(r => !r.id.startsWith('c-'));
    assert.equal(added.length, 1);
    assert.equal(added[0].breakfast, 12.375);
    assert.equal(added[0].total, 12.375);
    await compare(page, {...data.tables, calorie_records: [...data.tables.calorie_records, added[0]]});
    assert.deepEqual([...external], []);
    console.log(engine + ': import, cancel, repeat, conflict rollback, invalid file, 305 full rows, offline cold start and offline edit passed');
  } catch (error) {
    if (page && !page.isClosed()) {
      console.error(engine, (await page.locator('body').ariaSnapshot()).slice(-2500));
    }
    throw error;
  } finally {
    await browser.close();
  }
}

(async () => {
  assert(fs.readFileSync(path.join(root,'index.html'),'utf8').includes('<base href="/logit/">'),
    'Build with --base-href /logit/ before running this smoke test.');
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  try {
    for (const engine of (process.env.LOGIT_QA_ENGINES || 'chrome,webkit').split(',')) {
      await run(engine, 'http://127.0.0.1:' + server.address().port + prefix);
    }
  } finally { server.close(); }
})().catch(error => { console.error(error); process.exitCode = 1; });

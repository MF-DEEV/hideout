// Drive scripts/tools/share-test.html in a Chrome started with --remote-debugging-port.
// Usage: node scripts/tools/cdp.mjs <port> <start|tab|stop|state|frame|reload>
// "start" clicks the Start button with a user gesture, so getDisplayMedia() is allowed.

const [port = '9333', action = 'state'] = process.argv.slice(2);
const targets = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
const page = targets.find((t) => t.type === 'page' && t.url.includes('share-test.html'));
if (!page) {
  console.error('share-test.html tab not found');
  process.exit(1);
}
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((r) => ws.addEventListener('open', r, { once: true }));
let id = 0;
function send(method, params = {}) {
  const myId = ++id;
  ws.send(JSON.stringify({ id: myId, method, params }));
  return new Promise((resolve) => {
    ws.addEventListener('message', function onMsg(ev) {
      const msg = JSON.parse(ev.data);
      if (msg.id === myId) {
        ws.removeEventListener('message', onMsg);
        resolve(msg.result);
      }
    });
  });
}
const expr = {
  start: "document.getElementById('start').click(); 'clicked'",
  tab: "document.getElementById('tab').click(); 'clicked'",
  stop: "document.getElementById('stop').click(); 'clicked'",
  state: "document.getElementById('log').textContent",
  // Grab the current frame of the captured stream as a PNG data URL.
  frame: "(() => { const v = document.getElementById('preview'); const c = document.createElement('canvas'); c.width = v.videoWidth; c.height = v.videoHeight; c.getContext('2d').drawImage(v, 0, 0); return c.toDataURL('image/png'); })()",
}[action];
await send('Page.bringToFront');
if (action === 'reload') { await send('Page.reload', { ignoreCache: true }); console.log('reloaded'); ws.close(); process.exit(0); }
const res = await send('Runtime.evaluate', { expression: expr, userGesture: true, awaitPromise: false });
console.log(res?.result?.value ?? JSON.stringify(res));
ws.close();

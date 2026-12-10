// Drives the demo meeting page over the DevTools protocol.
// Usage: node scripts/demos/cdp.mjs <port> present|stop     click a button
//        node scripts/demos/cdp.mjs <port> where <id>       print a button's centre in screen points
//        node scripts/demos/cdp.mjs <port> sharing          print true while the page shares
//        node scripts/demos/cdp.mjs <port> save <file>      write the recorded share (meeting.html?record)
import { writeFileSync } from 'node:fs';

const [port = '9334', action = 'present', arg] = process.argv.slice(2);
const targets = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
const page = targets.find((t) => t.type === 'page' && t.url.includes('meeting.html'));
if (!page) { console.error('meeting.html not found'); process.exit(1); }
const ws = new WebSocket(page.webSocketDebuggerUrl);
ws.binaryType = 'arraybuffer';
await new Promise((r) => ws.addEventListener('open', r, { once: true }));

let next = 0;
function evaluate(expression) {
  const id = ++next;
  ws.send(JSON.stringify({ id, method: 'Runtime.evaluate', params: {
    expression, userGesture: true, awaitPromise: true, returnByValue: true } }));
  return new Promise((resolve, reject) => {
    const onMessage = (event) => {
      const msg = JSON.parse(event.data);
      if (msg.id !== id) return;
      ws.removeEventListener('message', onMessage);
      const details = msg.result?.exceptionDetails;
      if (details) reject(new Error(details.exception?.description ?? details.text));
      else resolve(msg.result?.result?.value);
    };
    ws.addEventListener('message', onMessage);
  });
}

if (action === 'present' || action === 'stop') {
  await evaluate(`document.getElementById('${action}').click(); 'ok'`);
} else if (action === 'where') {
  const [x, y] = await evaluate(`(() => {
    const r = document.getElementById('${arg}').getBoundingClientRect();
    return [Math.round(screenX + r.x + r.width / 2),
            Math.round(screenY + outerHeight - innerHeight + r.y + r.height / 2)];
  })()`);
  console.log(x, y);
} else if (action === 'sharing') {
  console.log(await evaluate(`document.body.classList.contains('sharing')`));
} else if (action === 'save') {
  const size = await evaluate('window.recordingDone.then((blob) => blob.size)');
  const chunk = 4 << 20;
  const parts = [];
  for (let at = 0; at < size; at += chunk) {
    const b64 = await evaluate(`window.recordingDone.then(async (blob) => {
      const bytes = new Uint8Array(await blob.slice(${at}, ${at + chunk}).arrayBuffer());
      let s = '';
      for (let i = 0; i < bytes.length; i += 0x8000) s += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
      return btoa(s);
    })`);
    parts.push(Buffer.from(b64, 'base64'));
  }
  writeFileSync(arg, Buffer.concat(parts));
  console.log(`${size} bytes`);
}
ws.close();

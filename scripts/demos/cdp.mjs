// Clicks a button in the demo meeting page over the DevTools protocol.
// Usage: node scripts/demos/cdp.mjs <port> <present|stop>
const [port = '9334', action = 'present'] = process.argv.slice(2);
const targets = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
const page = targets.find((t) => t.type === 'page' && t.url.includes('meeting.html'));
if (!page) { console.error('meeting.html not found'); process.exit(1); }
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((r) => ws.addEventListener('open', r, { once: true }));
ws.send(JSON.stringify({ id: 1, method: 'Runtime.evaluate', params: {
  expression: `document.getElementById('${action}').click(); 'ok'`, userGesture: true } }));
await new Promise((r) => ws.addEventListener('message', r, { once: true }));
ws.close();

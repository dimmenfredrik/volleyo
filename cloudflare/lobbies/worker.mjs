import { handle, hex } from './core.mjs';

// The service binding exposes this worker to the Pages /room function.
export default {
  async fetch(request, env) {
    if (request.method !== 'POST' || new URL(request.url).pathname !== '/room')
      return new Response('Not found', {status:404});
    if (request.headers.get('content-type')?.split(';')[0] !== 'application/json')
      return Response.json({error:'JSON required.'}, {status:400});
    const reader = request.body?.getReader();
    const chunks = [];
    let size = 0;
    if (reader) {
      for (;;) {
        const {value, done} = await reader.read();
        if (done) break;
        size += value.byteLength;
        if (size > 4096) {
          await reader.cancel();
          return Response.json({error:'Request too large.'}, {status:413});
        }
        chunks.push(value);
      }
    }
    const body = await new Blob(chunks).text();
    let data;
    try { data = JSON.parse(body); } catch { return Response.json({error:'Invalid JSON.'}, {status:400}); }
    if (!data || typeof data !== 'object') return Response.json({error:'Invalid request.'}, {status:400});
    if (data.action === 'create') data.code = hex(4).toUpperCase();
    const code = String(data.code ?? '').trim().toUpperCase();
    if (!/^[A-F0-9]{8}$/.test(code)) return Response.json({error:'Invalid room code.'}, {status:400});
    const stub = env.ROOMS.get(env.ROOMS.idFromName(code));
    return stub.fetch('https://room.internal/room', {
      method:'POST', headers:{'Content-Type':'application/json'}, body:JSON.stringify({...data, code})
    });
  }
};

export class Room {
  constructor(ctx) {
    this.ctx = ctx;
    // Serialize requests through persistence as well as the in-memory update.
    this.queue = Promise.resolve();
    this.rooms = null;
    this.lastSaved = 0;
  }
  fetch(request) {
    const run = this.queue.then(() => this.update(request));
    this.queue = run.catch(() => {});
    return run;
  }
  async update(request) {
    const data = await request.json();
    const now = Date.now();
    if (!this.rooms) {
      const saved = await this.ctx.storage.get('room');
      this.rooms = new Map(saved ? [[saved.code, saved]] : []);
      this.lastSaved = now;
    }
    const rooms = this.rooms;
    for (const [code, room] of rooms)
      if (now - room.last > 7200000) rooms.delete(code);
    try {
      const result = handle(rooms, data, now);
      const room = rooms.get(data.code);
      if (room) {
        // Movement and heartbeats are transient. Save at most every 10 seconds.
        // Phase changes and other game actions are saved immediately.
        if (!['state','move'].includes(data.action) || now - this.lastSaved >= 10000) {
          await this.ctx.storage.put('room', room);
          await this.ctx.storage.setAlarm(now + 7200000);
          this.lastSaved = now;
        }
      } else if (data.action === 'leave') {
        await this.ctx.storage.deleteAll();
        this.lastSaved = 0;
      }
      return Response.json(result, {headers:{'Cache-Control':'no-store'}});
    } catch (error) {
      return Response.json({error:error.message}, {status:400});
    }
  }
  alarm() {
    const run = this.queue.then(() => this.expire());
    this.queue = run.catch(() => {});
    return run;
  }
  async expire() {
    const saved = this.rooms ? [...this.rooms.values()][0] : await this.ctx.storage.get('room');
    if (saved && Date.now() - saved.last < 7200000) {
      await this.ctx.storage.setAlarm(saved.last + 7200000);
    } else {
      await this.ctx.storage.deleteAll();
      this.rooms = null;
    }
  }
}

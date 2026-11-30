import { DurableObject } from 'cloudflare:workers';
import type { Bindings } from '../types/env';

interface IncomingSocketPayload {
  type?: string;
  evt?: string;
  cmd?: string;
  sender?: string;
  content?: string;
  [key: string]: unknown;
}

export class RealtimeRoom extends DurableObject<Bindings> {
  constructor(ctx: DurableObjectState, env: Bindings) {
    super(ctx, env);
    this.ctx.blockConcurrencyWhile(async () => {
      this.ctx.storage.sql.exec(`
        CREATE TABLE IF NOT EXISTS room_messages (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          sender TEXT NOT NULL,
          content TEXT NOT NULL,
          created_at TEXT NOT NULL
        )
      `);
    });
  }

  async fetch(request: Request): Promise<Response> {
    const upgradeHeader = request.headers.get('Upgrade');
    if (upgradeHeader?.toLowerCase() !== 'websocket') {
      return new Response('Expected Upgrade: websocket', { status: 426 });
    }

    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);

    // Hibernation API: keeps idle WebSockets open without active CPU billing.
    this.ctx.acceptWebSocket(server);

    return new Response(null, {
      status: 101,
      webSocket: client,
    });
  }

  async webSocketMessage(ws: WebSocket, rawMessage: string | ArrayBuffer): Promise<void> {
    const text =
      typeof rawMessage === 'string'
        ? rawMessage
        : new TextDecoder().decode(rawMessage);

    let payload: IncomingSocketPayload;
    try {
      const parsed = JSON.parse(text);
      payload = typeof parsed === 'object' && parsed !== null ? parsed : { type: 'message', content: text };
    } catch {
      payload = { type: 'message', content: text };
    }

    const timestamp = new Date().toISOString();

    if (payload.type === 'ping') {
      ws.send(JSON.stringify({ type: 'pong', timestamp }));
      return;
    }

    // Relay ESP32 hardware events (READY, SLOT, BTN, NFC, PONG) and app commands
    // directly to peer sockets without persisting hardware traffic to SQLite.
    if (
      typeof payload.evt === 'string' ||
      (payload.type === 'esp32_cmd' && typeof payload.cmd === 'string')
    ) {
      const relayPayload = JSON.stringify(payload);
      for (const socket of this.ctx.getWebSockets()) {
        if (socket === ws) continue;
        try {
          socket.send(relayPayload);
        } catch {
          // Ignore broken sockets; Cloudflare invokes webSocketClose/webSocketError.
        }
      }
      return;
    }

    const content = payload.content?.trim();
    if (!content) {
      return;
    }

    const sender = payload.sender?.trim() || 'anon';
    this.ctx.storage.sql.exec(
      'INSERT INTO room_messages (sender, content, created_at) VALUES (?, ?, ?)',
      sender,
      content,
      timestamp,
    );

    const outgoing = JSON.stringify({
      type: 'message',
      sender,
      content,
      timestamp,
    });

    for (const socket of this.ctx.getWebSockets()) {
      try {
        socket.send(outgoing);
      } catch {
        // Ignore broken sockets; Cloudflare invokes webSocketClose/webSocketError.
      }
    }
  }

  async webSocketClose(ws: WebSocket, code: number, reason: string, _wasClean: boolean): Promise<void> {
    try {
      ws.close(code, reason || 'Connection closed');
    } catch {
      // Socket already closed.
    }
  }

  async webSocketError(ws: WebSocket): Promise<void> {
    try {
      ws.close(1011, 'WebSocket error');
    } catch {
      // Socket already closed.
    }
  }
}

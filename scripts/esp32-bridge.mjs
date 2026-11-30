/**
 * Puente Estelar — Bridge local Serial (ESP32 115200 baud) <-> WebSocket Durable Object.
 *
 * Uso (en Windows PowerShell desde la raíz del repo):
 *   1. Levanta la API: `npm run api:dev`
 *   2. Instala `serialport` temporalmente si aún no está instalado:
 *      `Remove-Item Env:npm_config_allow_scripts -ErrorAction SilentlyContinue; npm install --no-save serialport`
 *   3. Ejecuta el bridge indicando el puerto COM de tu ESP32:
 *      `node scripts/esp32-bridge.mjs --port COM3`
 *
 * Opciones:
 *   --port COMx                       Puerto serial del ESP32 (obligatorio)
 *   --baud 115200                     Baudrate serial (por defecto 115200)
 *   --ws ws://127.0.0.1:8787/ws/box-default   URL WebSocket del Durable Object
 */

import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);

function parseArgs(argv) {
  const args = {
    port: '',
    baud: 115200,
    ws: 'ws://127.0.0.1:8787/ws/box-default',
  };
  for (let i = 0; i < argv.length; i += 1) {
    const token = argv[i];
    if (token === '--port' && argv[i + 1]) {
      args.port = argv[++i];
    } else if (token === '--baud' && argv[i + 1]) {
      args.baud = Number(argv[++i]) || 115200;
    } else if (token === '--ws' && argv[i + 1]) {
      args.ws = argv[++i];
    }
  }
  return args;
}

const config = parseArgs(process.argv.slice(2));
if (!config.port) {
  console.error(
    'Falta --port COMx. Ejemplo: node scripts/esp32-bridge.mjs --port COM3',
  );
  process.exit(1);
}

let SerialPort;
let ReadlineParser;
try {
  ({ SerialPort } = await import('serialport'));
  ({ ReadlineParser } = await import('@serialport/parser-readline'));
} catch {
  try {
    ({ SerialPort } = require('serialport'));
    ({ ReadlineParser } = require('@serialport/parser-readline'));
  } catch {
    console.error(
      'No se encontró el paquete "serialport". Instálalo con:\n' +
        '  Remove-Item Env:npm_config_allow_scripts -ErrorAction SilentlyContinue\n' +
        '  npm install --no-save serialport',
    );
    process.exit(1);
  }
}

const serial = new SerialPort({
  path: config.port,
  baudRate: config.baud,
});

const parser = serial.pipe(new ReadlineParser({ delimiter: '\n' }));

let ws = null;
let reconnectTimer = null;

function connectWebSocket() {
  if (reconnectTimer) {
    clearTimeout(reconnectTimer);
    reconnectTimer = null;
  }

  console.log(`[WS] Conectando a ${config.ws} ...`);
  const socket = new WebSocket(config.ws);
  ws = socket;

  socket.addEventListener('open', () => {
    console.log(`[WS] Conectado a ${config.ws}`);
  });

  socket.addEventListener('message', (event) => {
    const raw = typeof event.data === 'string' ? event.data : '';
    if (!raw) return;
    try {
      const msg = JSON.parse(raw);
      if (msg && msg.type === 'esp32_cmd' && typeof msg.cmd === 'string') {
        const line = `${msg.cmd.trim()}\n`;
        serial.write(line);
        console.log(`[WS -> ESP32] ${msg.cmd.trim()}`);
      }
    } catch {
      // Ignorar mensajes no JSON
    }
  });

  socket.addEventListener('close', () => {
    console.warn('[WS] Desconectado. Reintentando en 2s...');
    ws = null;
    reconnectTimer = setTimeout(connectWebSocket, 2000);
  });

  socket.addEventListener('error', (err) => {
    console.error('[WS] Error:', err.message ?? err);
  });
}

serial.on('open', () => {
  console.log(`[Serial] Puerto ${config.port} abierto a ${config.baud} baud.`);
});

serial.on('error', (err) => {
  console.error('[Serial] Error:', err.message);
});

parser.on('data', (rawLine) => {
  const line = String(rawLine).trim();
  if (!line) return;
  console.log(`[ESP32 -> WS] ${line}`);
  if (!line.startsWith('{')) return;
  try {
    JSON.parse(line);
    if (ws && ws.readyState === WebSocket.OPEN) {
      ws.send(line);
    }
  } catch {
    // Línea no JSON (ej. banner de arranque del ESP32)
  }
});

connectWebSocket();

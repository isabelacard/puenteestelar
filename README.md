# Puente Estelar

Plataforma educativa bilingüe (Lengua de Señas Colombiana — LSC y español escrito) para cuidadores y niños, compuesta por una aplicación **Flutter** (Android + Web en Cloudflare Pages), un backend **Hono** sobre **Cloudflare Workers + D1 + Durable Objects** y una caja física IoT basada en **ESP32** con 16 LEDs, 2 botones físicos y lectura de tarjetas **NFC**.

![Arquitectura e Infraestructura General](./docs/diagrams/01_infraestructura_cloud.png)

---

## Estructura del Monorepo

```text
puenteestelar/
├── apps/
│   ├── api/                 # Hono 4.7 + Cloudflare Workers + Drizzle (D1) + Durable Objects (WS)
│   └── mobile/              # Flutter (Android con NFC + Web SPA en Cloudflare Pages)
├── docs/
│   ├── README.md            # Índice maestro y galería de diagramas
│   ├── diagrams/            # 8 diagramas técnicos PNG (2x) + fuentes vectoriales svg/
│   ├── arquitectura-e-infraestructura.md
│   ├── hardware-esp32.md
│   ├── backend-api-y-datos.md
│   ├── funcionalidades-y-flujos.md
│   └── context.md
├── firmware/
│   └── caja-esp32/          # Firmware Arduino/ESP32 (WiFiManager + WebSockets + 16 LEDs + 2 botones)
└── scripts/
    ├── generate_docs_diagrams.py   # Generador reproducible de los 8 diagramas SVG + PNG (Playwright)
    ├── android-dev.ps1             # Runner USB Android con adb reverse :8787
    └── esp32-bridge.mjs            # Puente opcional Serial 115200 <-> WebSocket local
```

---

## Documentación Técnica

| Documento | Qué cubre |
| :--- | :--- |
| [Índice de Documentación](./docs/README.md) | Mapa completo de documentos y galería de los 8 diagramas generados |
| [Arquitectura e Infraestructura](./docs/arquitectura-e-infraestructura.md) | Cloudflare Free Tier (Workers, D1, Durable Objects, Pages), Brevo, topologías de red y despliegue |
| [Módulo Hardware ESP32](./docs/hardware-esp32.md) | Esquema electrónico CAD, pinout GPIO, cronograma lógico de 16 LEDs, animaciones `millis()`, WiFiManager, NFC y protocolo |
| [Firmware Rápido ESP32](./firmware/caja-esp32/README.md) | Librerías Arduino IDE, pinout resumido y comandos de prueba por Monitor Serie |
| [Backend, Base de Datos y API](./docs/backend-api-y-datos.md) | Modelo ER en D1 + Durable Object SQLite, endpoints REST/WS, seguridad PBKDF2/JWT/OTP y Brevo |
| [Funcionalidades y Flujos](./docs/funcionalidades-y-flujos.md) | Modo Enseñanza (15 pasos), Modo Repaso (10 pasos), NFC, simulador de hardware, 75 palabras, 9 insignias y avatares |

Para regenerar todos los diagramas PNG tras cambios en la arquitectura o firmware:

```powershell
python scripts/generate_docs_diagrams.py
```

---

## Comandos Diarios

### 1. Backend (`apps/api`)

```powershell
# Aplicar migraciones D1 en local
npm run api:db:migrate:local

# Levantar API + D1 + WebSockets en local (http://127.0.0.1:8787)
npm run api:dev

# Levantar API accesible en red local LAN (para ESP32 en WiFi local)
npm run api:dev:lan

# Verificar tipos TypeScript
npm run api:typecheck
```

### 2. App Flutter (`apps/mobile`)

```powershell
# Análisis estático
npm run mobile:analyze

# Correr en navegador (conecta a http://127.0.0.1:8787 por defecto)
cd apps/mobile
flutter run -d chrome

# Correr en teléfono Android físico por USB (adb reverse tcp:8787)
powershell -ExecutionPolicy Bypass -File scripts/android-dev.ps1

# Correr en emulador Android (conecta a http://10.0.2.2:8787 por defecto)
flutter run -d android
```

### 3. Bridge Serial Opcional para ESP32

```powershell
node scripts/esp32-bridge.mjs --port COM3
```

---

## Deploy en Cloudflare (Capa Gratuita)

### Backend (Workers + D1 + Durable Objects)

```powershell
cd apps/api
npx wrangler login
npm run db:migrate:remote
npm run deploy
```

### Web (Cloudflare Pages)

```powershell
cd apps/mobile
flutter build web --release --dart-define=API_URL=https://puenteestelar-api.danielmax547.workers.dev
npx wrangler pages deploy build/web --project-name=puenteestelar-web
```

# Contexto del Proyecto — Puente Estelar

> Documento vivo de contexto para continuar el desarrollo en futuras sesiones sin perder decisiones, estado ni trucos del entorno local.

- **Última actualización:** 2026-12-02
- **Índice de documentación técnica:** [docs/README.md](./README.md)

---

## 1. Stack aprobado (100% Cloudflare Free Tier)

- **Frontend único (Android + Web):** Flutter (`apps/mobile`, Riverpod 3.5 + GoRouter 18 + Dio + `web_socket_channel` + `nfc_manager` + `video_player` + `flutter_svg`) -> Web en **Cloudflare Pages** (`https://puenteestelar.pages.dev`, con `web/_redirects` para SPA).
- **Backend HTTP:** **Hono** (`^4.7.4`, TypeScript) sobre **Cloudflare Workers** (`apps/api`, `puenteestelar-api.danielmax547.workers.dev`) + Zod + Drizzle ORM.
- **Base de datos relacional:** **Cloudflare D1** (`puenteestelar-db`, `database_id: 6718fd43-70bc-49ac-973b-1d889dfc8d12`, SQLite serverless, 5 GB / 5M lecturas / 100k escrituras por día).
- **Tiempo real:** **Cloudflare Durable Objects** (`RealtimeRoom` con `new_sqlite_classes` en `wrangler.jsonc`) y **WebSocket Hibernation API** (100k req/día, 20 mensajes entrantes = 1 req, salientes gratis).
- **Correo transaccional:** **Brevo API v3** (`BREVO_API_KEY`, `EMAIL_FROM_ADDRESS`) con `ConsoleEmailProvider` como fallback automático en desarrollo local.
- **Hardware IoT:** **ESP32** (`firmware/caja-esp32/caja-esp32.ino`) con WiFiManager (`PuenteEstelar-Caja`), cliente WebSocket directo a `/ws/box-default`, 16 LEDs en 4 grupos (`SEL1`, `SEL2`, `OK`, `NO`) y 2 botones físicos (`BTN_OK`, `BTN_NO`), complementado por tarjetas NFC NDEF (`PE:<LETRA>:<DT|ABC>`) leídas desde Android.

---

## 2. Estado actual implementado

- **Backend (`apps/api`):**
  - `GET /api/health` verifica D1 (`SELECT 1 as ok`).
  - `POST/GET/PATCH /api/auth/*`: registro, OTP 6 dígitos (`verify-email`, `resend-verification`), login PBKDF2-SHA256 + JWT HS256 (7 días), `me`, `profile` (avatares cuidador/niño), recuperación de contraseña (`forgot-password`, `verify-reset-otp`, `reset-password`).
  - `GET/POST /api/progress/*`: progreso por planetas (`familia`, `tiempo`, `emocion`), validación secuencial de niveles, rachas UTC, 9 insignias, recompensas de avatar por nivel (`1..15`) y modo repaso.
  - `POST /api/invitations`: envío de invitaciones con rate-limit (5/24h, cooldown 1h por destinatario).
  - `GET /api/dev/email-preview/:template`: vista previa local de las 4 plantillas HTML (`verify`, `reset`, `welcome`, `invite`).
  - `GET /ws/:room`: delega a `RealtimeRoom`, hace relay directo de `esp32_cmd` y eventos (`READY`, `SLOT`, `BTN`, `NFC`, `PONG`, `TEST_OK`) sin persistirlos en SQLite, y persiste chat general en `room_messages`.
  - Esquema Drizzle en `src/db/schema.ts` con 5 tablas y 4 migraciones (`drizzle/0000`–`0003`).
- **App (`apps/mobile`):**
  - Estructura feature-first (`core/` + 9 módulos en `features/`).
  - Modo Enseñanza (15 `TeachingStep`), Modo Repaso (10 `ReviewStep`), catálogo de 3 planetas / 15 niveles / 75 palabras (`WordCatalog`), lector NFC Android (`PhoneNfcReader`), simulador de hardware integrado (`HardwareSimulatorSheet`) y vibración háptica (`AppHaptics`).
- **Documentación y diagramas:**
  - 8 diagramas técnicos vectoriales (`docs/diagrams/svg/*.svg`) y PNG 2x (`docs/diagrams/*.png`) generados vía `python scripts/generate_docs_diagrams.py` con Playwright.
  - Suite completa en `docs/` y `firmware/caja-esp32/README.md`.

---

## 3. Gotchas del entorno local (Windows)

- **Usar `npm` (no `pnpm`):** `pnpm` tiene el shim roto en PATH.
- **Instalar paquetes npm en `apps/api` o raíz (ej. `serialport` para `esp32-bridge.mjs`):** en npm 11 existe `npm_config_allow_scripts` en el entorno que dispara `EALLOWSCRIPTS`. Para instalar paquetes nuevos:
  ```powershell
  Remove-Item Env:npm_config_allow_scripts -ErrorAction SilentlyContinue
  npm install --ignore-scripts
  ```
- **OneDrive:** el repo está dentro de OneDrive; si aparecen errores `EPERM`/`EBUSY` con `node_modules/` o `.dart_tool/`, mover el repo a `C:\dev\puenteestelar`.
- **Sin Docker en local:** `wrangler dev` emula Workers, D1 y Durable Objects directamente en `http://127.0.0.1:8787` (en emulador Android, `Env.apiUrl` usa `http://10.0.2.2:8787`; en teléfono Android físico USB usar `scripts/android-dev.ps1` con `adb reverse tcp:8787 tcp:8787`; para ESP32 físico en WiFi local usar `npm run api:dev:lan`).
- **Regla al añadir tablas:** editar `apps/api/src/db/schema.ts` -> correr `npm run api:db:generate` -> correr `npm run api:db:migrate:local`.

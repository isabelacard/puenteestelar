# Arquitectura e Infraestructura — Puente Estelar

Documento de referencia de la infraestructura cloud, servicios externos, topologías de red y entornos de ejecución de **Puente Estelar**.

---

## 1. Arquitectura General del Sistema

![Infraestructura y Arquitectura General](./diagrams/01_infraestructura_cloud.png)

La plataforma opera sobre **Cloudflare Free Tier** sin servidores dedicados ni contenedores Docker:

| Capa | Tecnología | Ubicación en el Repo | Función principal |
| :--- | :--- | :--- | :--- |
| **Frontend Móvil / Web** | Flutter (Riverpod 3.5, GoRouter 18, Dio, `web_socket_channel`, `nfc_manager`) | [apps/mobile/](../apps/mobile/) | App única para Android (APK con lector NFC nativo y háptica) y Web SPA desplegada en Cloudflare Pages (`https://puenteestelar.pages.dev`). |
| **API Edge HTTP** | Hono 4.7 + Zod + Drizzle ORM | [apps/api/src/](../apps/api/src/) | API REST serverless sobre Cloudflare Workers (`puenteestelar-api.danielmax547.workers.dev`): auth JWT/OTP, progreso, invitaciones y upgrade a WebSocket. |
| **Base de Datos** | Cloudflare D1 (`puenteestelar-db`) | [apps/api/src/db/schema.ts](../apps/api/src/db/schema.ts) | SQLite serverless con 5 tablas relacionales (`users`, `email_otps`, `password_resets`, `invitations`, `user_progress`). |
| **Tiempo Real (WS)** | Cloudflare Durable Objects (`RealtimeRoom`) | [apps/api/src/realtime/realtime-room.ts](../apps/api/src/realtime/realtime-room.ts) | Sala `/ws/:room` (por defecto `/ws/box-default`) con **WebSocket Hibernation API** y SQLite embebido (`room_messages`). |
| **Hardware IoT** | Arduino / ESP32 DevKit v1 | [firmware/caja-esp32/caja-esp32.ino](../firmware/caja-esp32/caja-esp32.ino) | Caja física con 16 LEDs en 4 grupos, 2 botones físicos y conexión WiFi/WebSocket directa a la API (o por USB vía bridge). |
| **Correo Transaccional** | Brevo API v3 (`https://api.brevo.com/v3/smtp/email`) | [apps/api/src/lib/email.ts](../apps/api/src/lib/email.ts) | Envío de códigos OTP de verificación/recuperación, bienvenida e invitaciones; en desarrollo usa `ConsoleEmailProvider`. |

### Cuotas de Capa Gratuita (Cloudflare)

- **Cloudflare Pages:** Tráfico y despliegues web estáticos ilimitados (enrutamiento SPA mediante `apps/mobile/web/_redirects`).
- **Cloudflare Workers:** Ejecución serverless en el edge; sin cobros sorpresa al superar cuotas diarias.
- **Cloudflare D1:** Hasta 5 GB de almacenamiento, 5 millones de lecturas/día y 100 mil escrituras/día en capa gratuita.
- **Durable Objects (`new_sqlite_classes`):** WebSocket Hibernation API mantiene sockets inactivos abiertos sin consumo activo de CPU (100k req/día; 20 mensajes entrantes = 1 req, salientes gratis).

---

## 2. Diagrama de Red y Topologías de Conexión

![Topologías de Red](./diagrams/02_topologia_red.png)

### 2.1 Topología de Producción (WiFi Directo + TLS)

1. La **Caja ESP32** se conecta en modo estación (`WIFI_STA`) al router WiFi local y abre una conexión TLS segura (`wss://puenteestelar-api.danielmax547.workers.dev/ws/box-default`).
2. La **App Flutter (Android o Web)** se conecta por `HTTPS` a los endpoints REST y por `WSS` a la misma sala `/ws/box-default`.
3. El **Durable Object `RealtimeRoom`** actúa como bus de eventos en tiempo real:
   - Los comandos `{"type":"esp32_cmd","cmd":"..."}` enviados por la app llegan al ESP32.
   - Los eventos físicos `{"evt":"BTN",...}`, `{"evt":"READY",...}`, `{"evt":"SLOT",...}`, `{"evt":"PONG",...}` enviados por el ESP32 llegan a la app.
   - Si un teléfono Android lee una tarjeta NFC (`PE:<LETRA>:<MAZO>`), además de procesarla localmente la retransmite como `{"evt":"NFC","char":...,"deck":...}` para sincronizar clientes web o espectadores en la misma sala.
4. No requiere PC intermedio, IP pública fija ni apertura de puertos en el router del hogar/escuela.

### 2.2 Topología de Provisioning Inicial (Portal Cautivo WiFiManager)

Cuando el ESP32 arranca sin credenciales WiFi guardadas (o cuando el usuario borra la red manteniendo ambos botones pulsados al encender o durante 8 segundos en `M_ESPERA`):

1. Levanta el punto de acceso **`PuenteEstelar-Caja`** con contraseña **`puente123`** en modo **no bloqueante** (`wm.setConfigPortalBlocking(false)`), mientras los 8 LEDs azules parpadean juntos cada 500 ms.
2. El cuidador se conecta desde el celular al portal cautivo (`192.168.4.1`), elige la red WiFi local, introduce la clave y opcionalmente ajusta la URL del servidor WebSocket (`ws://` o `wss://`).
3. Al guardar, `guardarParametros()` persiste la URL en memoria flash NVS (`Preferences("caja")`, clave `"servidor"`) y el dispositivo reconecta como cliente WiFi.

### 2.3 Topología de Desarrollo Local (Windows)

El entorno local emula Workers, D1 y Durable Objects sin Docker usando `wrangler dev`:

- **API Local:** `npm run api:dev` escucha en `http://127.0.0.1:8787`; `npm run api:dev:lan` expone `0.0.0.0:8787` para que un ESP32 o teléfono en la misma LAN apunte a `ws://<IP-del-PC>:8787/ws/box-default`.
- **Resolución automática de URL en Flutter** ([env.dart](../apps/mobile/lib/core/config/env.dart)):
  - `--dart-define=API_URL=...` tiene prioridad absoluta.
  - En `--release` usa `https://puenteestelar-api.danielmax547.workers.dev`.
  - En `--debug` Web usa `http://127.0.0.1:8787`; en `--debug` Android emulador usa `http://10.0.2.2:8787`.
- **Teléfono Android físico por USB:** [scripts/android-dev.ps1](../scripts/android-dev.ps1) espera el dispositivo vía `adb`, ejecuta `adb reverse tcp:8787 tcp:8787` (para que el teléfono vea el backend del PC en su `127.0.0.1:8787`) y lanza `flutter run` con `--dart-define=API_URL=http://127.0.0.1:8787`.
- **Bridge USB Serial alternativo:** [scripts/esp32-bridge.mjs](../scripts/esp32-bridge.mjs) conecta un ESP32 por puerto COM (`115200` baud) al WebSocket local (`ws://127.0.0.1:8787/ws/box-default`) cuando se prueba sin WiFi.

---

## 3. Variables de Entorno, Secretos y Configuración

Definidos en [apps/api/wrangler.jsonc](../apps/api/wrangler.jsonc) y [apps/api/src/types/env.ts](../apps/api/src/types/env.ts):

| Variable / Binding | Tipo | Uso |
| :--- | :--- | :--- |
| `DB` | Binding D1 | Base de datos `puenteestelar-db` (`database_id: 6718fd43-70bc-49ac-973b-1d889dfc8d12`). |
| `REALTIME_ROOM` | Binding Durable Object | Clase `RealtimeRoom` con migración SQLite `v1`. |
| `CORS_ORIGIN` | Var (`wrangler.jsonc`) | Orígenes permitidos en CORS (actualmente `*`). |
| `EMAIL_FROM_NAME` | Var (`wrangler.jsonc`) | Nombre remitente (`"Puente Estelar"`). |
| `APP_PUBLIC_URL` | Var (`wrangler.jsonc`) | URL pública en plantillas de correo (`https://puenteestelar.pages.dev`). |
| `EMAIL_PROVIDER` | Var opcional | `'brevo'` o `'console'`. Si falta `BREVO_API_KEY` o vale `'console'`, imprime los correos en consola. |
| `JWT_SECRET` | Secret (`.dev.vars` / Wrangler) | Clave HMAC-SHA256 para tokens JWT y hash de OTPs. En local tiene fallback de desarrollo. |
| `BREVO_API_KEY` | Secret (`.dev.vars` / Wrangler) | API Key v3 (`xkeysib-...`) de Brevo. |
| `EMAIL_FROM_ADDRESS` | Secret (`.dev.vars` / Wrangler) | Correo remitente verificado en Brevo. |

---

## 4. Flujo de Comunicación en Tiempo Real (Mermaid)

```mermaid
sequenceDiagram
    autonumber
    participant NFC as Tarjetas NFC / Botones
    participant ESP as Caja ESP32
    participant DO as Durable Object (RealtimeRoom)
    participant APP as App Flutter (Android/Web)

    ESP->>DO: WSS Connect /ws/box-default
    ESP->>DO: {"evt":"READY","slots":2}
    DO-->>APP: Relay {"evt":"READY","slots":2}
    APP->>DO: {"type":"esp32_cmd","cmd":"SLOT:1"}
    DO-->>ESP: Relay {"type":"esp32_cmd","cmd":"SLOT:1"}
    ESP->>ESP: Modo M_GUIA + E_TRANSICION (LEDs SEL1)
    ESP->>DO: {"evt":"SLOT","val":1,"modo":"GUIA"}

    NFC->>APP: Lee tag NDEF PE:M:DT (Android)
    APP->>DO: {"evt":"NFC","char":"M","deck":"DT"}
    APP->>DO: {"type":"esp32_cmd","cmd":"VALIDAR"}
    DO-->>ESP: Relay {"type":"esp32_cmd","cmd":"VALIDAR"}
    ESP->>ESP: LEDs OK/NO alternan 600 ms (botones armados)

    NFC->>ESP: Cuidador pulsa BTN_OK (GPIO 32)
    ESP->>DO: {"evt":"BTN","res":"BIEN","slot":0}
    DO-->>APP: Relay {"evt":"BTN","res":"BIEN","slot":0}
    APP->>DO: {"type":"esp32_cmd","cmd":"BIEN"}
    DO-->>ESP: Relay {"type":"esp32_cmd","cmd":"BIEN"}
    ESP->>ESP: Efecto E_OK (cascada verde 1800 ms)
```

---

## 5. Comandos de Operación y Despliegue

```powershell
# Backend local + migraciones
npm run api:db:migrate:local
npm run api:dev          # http://127.0.0.1:8787
npm run api:dev:lan      # http://0.0.0.0:8787 (para ESP32 en red local)
npm run api:typecheck

# Despliegue backend a Cloudflare
cd apps/api
npm run db:migrate:remote
npm run deploy

# App móvil / web
npm run mobile:analyze
powershell -ExecutionPolicy Bypass -File scripts/android-dev.ps1

# Build y despliegue Web a Cloudflare Pages
cd apps/mobile
flutter build web --release --dart-define=API_URL=https://puenteestelar-api.danielmax547.workers.dev
npx wrangler pages deploy build/web --project-name=puenteestelar-web
```

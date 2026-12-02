# Backend, Base de Datos y API — Puente Estelar

Documentación técnica de `apps/api`: **Hono 4.7** sobre **Cloudflare Workers**, persistencia en **Cloudflare D1** con **Drizzle ORM**, mensajería en tiempo real con **Durable Objects (`RealtimeRoom`)** y correos vía **Brevo API v3**.

![Modelo de Datos y Mapa de API](./diagrams/07_modelo_datos_y_api.png)

---

## 1. Modelo de Datos (Cloudflare D1 + Durable Object SQLite)

Esquema definido en [apps/api/src/db/schema.ts](../apps/api/src/db/schema.ts) con migraciones SQL en [apps/api/drizzle/](../apps/api/drizzle/) (`0000` a `0003`).

### 1.1 Tablas en Cloudflare D1 (`puenteestelar-db`)

| Tabla | Clave Primaria / Relaciones | Campos Principales | Propósito |
| :--- | :--- | :--- | :--- |
| **`users`** | `id` (`TEXT` UUID) | `email` (`UNIQUE`), `display_name`, `phone`, `password_hash`, `email_verified`, `email_verified_at`, `onboarding_completed`, `caregiver_name`, `caregiver_config` (JSON), `child_name`, `child_config` (JSON), `created_at`, `updated_at` | Cuentas de cuidadores, estado de verificación/onboarding y personalización de los dos avatares (cuidador y niño). |
| **`email_otps`** | `id` (`TEXT`), FK `user_id -> users.id` (`ON DELETE CASCADE`) | `email`, `purpose` (`'verify_email' \| 'password_reset'`), `code_hash`, `attempts`, `expires_at`, `consumed_at`, `created_at` | Códigos OTP de 6 dígitos hasheados con índice compuesto `idx_email_otps_lookup(email, purpose, created_at)`. |
| **`password_resets`** | `id` (`TEXT`), FK `user_id -> users.id` (`ON DELETE CASCADE`) | `token_hash`, `expires_at`, `used_at`, `created_at` | Tokens temporales de un solo uso emitidos tras verificar un OTP de recuperación. |
| **`invitations`** | `id` (`TEXT`), FK `inviter_user_id -> users.id` (`ON DELETE CASCADE`) | `recipient_email`, `recipient_name`, `personal_message`, `sent_at` | Registro y control de tasa de invitaciones enviadas, con índice `idx_invitations_inviter_date(inviter_user_id, sent_at)`. |
| **`user_progress`** | `user_id` (`PK` + `FK -> users.id`, `ON DELETE CASCADE`) | `completed_levels_json`, `activity_dates_json`, `review_lsc_correct`, `review_spanish_correct`, `consecutive_no_hints_levels`, `max_consecutive_no_hints_levels`, `max_word_corrections_in_level`, `unlocked_badges_json`, `updated_at` | Progreso pedagógico completo, racha diaria (fechas UTC `YYYY-MM-DD`), métricas de repaso/sin pistas/correcciones e insignias desbloqueadas. |

### 1.2 Tabla Interna del Durable Object (`RealtimeRoom`)

Definida en [realtime-room.ts](../apps/api/src/realtime/realtime-room.ts) dentro del SQLite propio de cada instancia de sala (`idFromName(room)`):

- **`room_messages`**: `id` (`INTEGER PRIMARY KEY AUTOINCREMENT`), `sender` (`TEXT`), `content` (`TEXT`), `created_at` (`TEXT`).
- **Aislamiento de tráfico:** Los mensajes de hardware/NFC (`payload.evt` o `payload.type === 'esp32_cmd'`) se reenvían directamente a los sockets pares de la sala **sin escribirse en SQLite**; los `ping` responden `{"type":"pong","timestamp":...}` solo al emisor.

---

## 2. Seguridad Criptográfica y Control de Abuso

Implementado en [crypto.ts](../apps/api/src/lib/crypto.ts), [otp.ts](../apps/api/src/lib/otp.ts) y [middleware/auth.ts](../apps/api/src/middleware/auth.ts):

- **Contraseñas:** `PBKDF2-SHA256` vía Web Crypto API (`100,000` iteraciones, salt aleatorio de `16` bytes, clave de `256` bits, almacenado como `pbkdf2_sha256$100000$<salt>$<hash>`). Comparación en tiempo constante (`constantTimeEqual`).
- **Tokens JWT:** `HS256` firmados con `JWT_SECRET` (expiración: **7 días** / `604,800` s). El middleware `requireAuth` exige `Authorization: Bearer <token>` y expone `userId` y `userEmail` en el contexto Hono.
- **Códigos OTP (6 dígitos):**
  - Generados sin sesgo módulo usando **rejection sampling** sobre `crypto.getRandomValues(Uint32Array)`.
  - Almacenados como `SHA-256("${purpose}:${email}:${code}:${JWT_SECRET}")` y verificados con `constantTimeEqualHex`.
  - **TTL:** `10 min` para `verify_email`; `15 min` para `password_reset`.
  - **Protecciones:** Cooldown de **60 segundos** entre envíos, máximo **5 intentos fallidos** por OTP y tope de **10 códigos cada 24 horas** por correo.
  - Al emitir un nuevo OTP, invalida automáticamente los OTP previos no consumidos para ese correo y propósito.

---

## 3. Referencia de Endpoints HTTP y WebSocket

Entrypoint: [apps/api/src/index.ts](../apps/api/src/index.ts). Todas las entradas JSON se validan con `@hono/zod-validator`.

### 3.1 Salud y Desarrollo

| Método | Ruta | Auth | Descripción |
| :---: | :--- | :---: | :--- |
| `GET` | `/` | No | Metadatos del servicio y listado de prefijos de rutas. |
| `GET` | `/api/health` | No | Ejecuta `SELECT 1 as ok` en D1; devuelve `200` (`db: "up"`) o `503` (`db: "down"`). |
| `GET` | `/api/dev/email-preview/:template` | Local | Previsualiza HTML de correos (`verify`, `reset`, `welcome`, `invite`) solo en `localhost`/`127.0.0.1` o modo `console`. |
| `GET` | `/ws/:room` | No | Valida `Upgrade: websocket` (si no, `426`) y delega a `REALTIME_ROOM` (`101 Switching Protocols`). |

### 3.2 Autenticación y Perfil (`/api/auth`)

Fuente: [apps/api/src/routes/auth.ts](../apps/api/src/routes/auth.ts).

| Método | Ruta | Auth | Comportamiento y Reglas Clave |
| :---: | :--- | :---: | :--- |
| `POST` | `/api/auth/register` | No | Crea cuenta (o sobrescribe cuenta no verificada), inicializa `user_progress`, emite OTP `verify_email` y envía correo (`201`). Si ya está verificada devuelve `409`. |
| `POST` | `/api/auth/verify-email` | No | Valida OTP de 6 dígitos, marca `emailVerified = true`, envía correo de bienvenida en segundo plano (`waitUntil`) y retorna `{ token, user }`. |
| `POST` | `/api/auth/resend-verification` | No | Reenvía OTP respetando cooldown de 60 s (`429 OTP_COOLDOWN`) y tope diario (`429 OTP_DAILY_LIMIT`). Respuesta neutra si no existe o ya verificó. |
| `POST` | `/api/auth/login` | No | Verifica PBKDF2. Si falta verificar correo retorna `403 EMAIL_NOT_VERIFIED`; si es válido retorna `{ token, user }`. |
| `GET` | `/api/auth/me` | JWT | Devuelve `{ user }` serializado con configuraciones de `caregiver` y `child`. |
| `PATCH` | `/api/auth/profile` | JWT | Actualiza `displayName`, `email` (valida unicidad `409`), `phone`, `password`, `onboardingCompleted`, `caregiverName/Config`, `childName/Config`. |
| `POST` | `/api/auth/forgot-password` | No | Emite OTP `password_reset` (TTL 15 min) si el correo existe y responde mensaje neutro (`200`), salvo cooldown (`429`). |
| `POST` | `/api/auth/verify-reset-otp` | No | Consume el OTP de reset, invalida tokens de reset previos y emite `resetToken` (TTL 10 min, hash SHA-256). |
| `POST` | `/api/auth/reset-password` | No | Valida `resetToken` vigente no usado, actualiza `passwordHash`, marca correo como verificado y consume el token. |

### 3.3 Progreso y Gamificación (`/api/progress`)

Fuente: [apps/api/src/routes/progress.ts](../apps/api/src/routes/progress.ts) y [apps/api/src/lib/progress.ts](../apps/api/src/lib/progress.ts).

| Método | Ruta | Auth | Comportamiento y Reglas Clave |
| :---: | :--- | :---: | :--- |
| `GET` | `/api/progress` | JWT | Retorna `{ progress }` con `streakDays`, `activityDates`, `reviewUnlocked`, `planets`, `stats` y `badges`. Acepta `?today=YYYY-MM-DD`. |
| `POST` | `/api/progress/level-complete` | JWT | Valida desbloqueo secuencial de planeta y nivel (`1..5`), actualiza racha, pistas consecutivas, correcciones, evalúa 9 insignias y recompensas de avatar. |
| `POST` | `/api/progress/review-session` | JWT | Requiere al menos 1 nivel completado (`400` si no). Suma `lscCorrectDelta`, `spanishCorrectDelta`, actualiza correcciones, racha y reevalúa insignias. |

### 3.4 Invitaciones (`/api/invitations`)

Fuente: [apps/api/src/routes/invitations.ts](../apps/api/src/routes/invitations.ts).

| Método | Ruta | Auth | Comportamiento y Reglas Clave |
| :---: | :--- | :---: | :--- |
| `POST` | `/api/invitations` | JWT | Envía invitación por correo con `replyTo` del cuidador. Reglas: no auto-invitarse (`400`), máximo **5 invitaciones en 24 h** (`429`), cooldown de **1 hora al mismo destinatario** (`429`). |

---

## 4. Servicio de Correos (Brevo + Preview Local)

Implementado en [email.ts](../apps/api/src/lib/email.ts) y [email-templates.ts](../apps/api/src/lib/email-templates.ts):

- **`BrevoEmailProvider`:** Activo cuando existe `BREVO_API_KEY` (formato `xkeysib-...`) y `EMAIL_FROM_ADDRESS`, salvo que `EMAIL_PROVIDER=console`. Envía vía `POST https://api.brevo.com/v3/smtp/email`.
- **`ConsoleEmailProvider`:** Fallback automático en desarrollo local; imprime destinatario, asunto y cuerpo en texto plano en la terminal de `wrangler dev` para leer los OTP sin gastar cuota.
- **4 plantillas HTML:** Verificación de cuenta (`verify`), Recuperación de contraseña (`reset`), Bienvenida (`welcome`) e Invitación (`invite`).

# Puente Estelar

Monorepo con aplicación **Flutter** (Android + Web en Cloudflare Pages) y backend **Hono** sobre **Cloudflare Workers + D1 + Durable Objects**.

## Estructura

```text
puenteestelar/
└── apps/
    ├── api/        # Hono + Cloudflare Workers + Drizzle (D1) + Durable Objects (WS)
    └── mobile/     # Flutter (Android + Web)
```

## Comandos diarios

### 1. Backend (`apps/api`)

```powershell
# Aplicar migraciones D1 en local
npm run api:db:migrate:local

# Levantar API + D1 + WebSockets en local (http://127.0.0.1:8787)
npm run api:dev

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

# Correr en emulador Android (conecta a http://10.0.2.2:8787 por defecto)
flutter run -d android
```

## Deploy en Cloudflare (Capa Gratuita)

### Backend (Workers + D1)

```powershell
cd apps/api
npx wrangler login
npx wrangler d1 create puenteestelar-db
# Pegar el database_id generado en apps/api/wrangler.jsonc
npm run db:migrate:remote
npm run deploy
```

### Web (Cloudflare Pages)

```powershell
cd apps/mobile
flutter build web --release --dart-define=API_URL=https://tu-worker.workers.dev
npx wrangler pages deploy build/web --project-name=puenteestelar-web
```

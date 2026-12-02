# Funcionalidades, Flujos Pedagógicos y App Flutter — Puente Estelar

Documentación funcional completa de la aplicación **Flutter** (`apps/mobile`), su arquitectura interna, navegación, sincronización con la caja ESP32 y sistema de gamificación en Lengua de Señas Colombiana (LSC) y español escrito.

---

## 1. Arquitectura de la App Flutter

![Arquitectura Flutter, Rutas y Gamificación](./diagrams/08_arquitectura_app_flutter.png)

### 1.1 Organización del Código (`apps/mobile/lib/`)

| Directorio | Responsabilidad | Archivos Clave |
| :--- | :--- | :--- |
| **`core/config/`** | Resolución de URLs HTTP/WS según entorno (`--dart-define=API_URL`, `kReleaseMode`, Web vs Emulador Android) | [env.dart](../apps/mobile/lib/core/config/env.dart) |
| **`core/router/`** | Enrutamiento declarativo con `GoRouter` y guard reactivo ligado a `authProvider` (`_AuthRouterRefresh`) | [app_router.dart](../apps/mobile/lib/core/router/app_router.dart) |
| **`core/haptics/`** | Vibración multiplataforma (canal nativo Android + Taptic iOS + `navigator.vibrate` Web) con ciclo de vida | [app_haptics.dart](../apps/mobile/lib/core/haptics/app_haptics.dart) |
| **`core/network/` & `storage/`** | Cliente `Dio` con interceptor JWT y almacenamiento local de sesión | — |
| **`features/auth/` & `onboarding/`** | Registro, OTP de correo, login, recuperación de contraseña, tutorial y creación inicial de avatares | — |
| **`features/teaching/`** | Sesión guiada de 15 pasos, catálogo de 75 palabras, servicio WebSocket/ESP32, lector NFC y simulador | [teaching_session_provider.dart](../apps/mobile/lib/features/teaching/providers/teaching_session_provider.dart), [box_hardware_service.dart](../apps/mobile/lib/features/teaching/data/box_hardware_service.dart), [phone_nfc_reader.dart](../apps/mobile/lib/features/teaching/data/phone_nfc_reader.dart), [hardware_simulator_sheet.dart](../apps/mobile/lib/features/teaching/presentation/widgets/hardware_simulator_sheet.dart) |
| **`features/review/`** | Sesión de repaso sin NFC (palabras aleatorias, solo botones físicos / simulados) | [review_session_provider.dart](../apps/mobile/lib/features/review/providers/review_session_provider.dart) |
| **`features/home/`, `progress/`, `badges/`, `characters/`, `profile/`** | Mapa espacial de 3 planetas, rachas, 9 insignias, personalizador de avatares (cuidador + niño), edición de perfil e invitaciones | — |

### 1.2 Navegación y Guards (`GoRouter`)

1. **Sin sesión (`!auth.isAuthenticated`):** Cualquier ruta privada redirige a `/auth?tab=login`. Rutas públicas: `/`, `/auth`, `/forgot-password`, `/verify-email`.
2. **Autenticado sin onboarding (`!auth.onboardingCompleted`):** Redirige a `/onboarding/tutorial` -> `/onboarding/caregiver` -> `/onboarding/child`.
3. **Autenticado y listo:** Shell con barra inferior de 4 pestañas (`/home`, `/badges`, `/customize`, `/profile`) más rutas de pantalla completa en `_rootNavigatorKey` (`/home/planet/:planetId`, `/teach/:planetId/:levelNumber`, `/review/:planetId/:levelNumber`, `/profile/edit`, `/tutorial-help`).

---

## 2. Flujo Pedagógico: Modo Enseñanza y Modo Repaso

![Flujo Pedagógico: Modo Enseñanza y Modo Repaso](./diagrams/06_flujo_sesion_ensenanza.png)

### 2.1 Modo Enseñanza (`TeachingSessionNotifier`)

Cada nivel consta de **5 palabras**. Por cada palabra se ejecuta un ciclo guiado entre el **Cuidador** y el **Niño**, manteniendo sincronizados los LEDs de la caja ESP32 mediante `listenSelf()` y la vibración del teléfono mediante `AppHaptics`:

| Etapa (`TeachingStep`) | Quién actúa | `hardwareMode` (ESP32) | Comportamiento App + Hardware + Háptica |
| :--- | :--- | :---: | :--- |
| `caregiverIntro` | Cuidador | `SLOT:1` | Presenta imagen/palabra. Si escanea una tarjeta NFC del mazo `DT`, pasa directo a `caregiverSpell`. |
| `caregiverSpell` | Cuidador | `SLOT:1` | Escanea tarjetas NFC del mazo **Dactilológico (`DT`)** (ignora `ABC`). Al llenar todos los slots evalúa acento y `Ñ`. |
| `caregiverSpellError` | Cuidador | `SLOT:1` | Envía `MAL` al ESP32 (`E_ERROR`). Letras erróneas quedan en rosado (`✕`) 5 s o hasta ser reemplazadas por nueva lectura. |
| `caregiverSpellSuccess` | Cuidador | `SLOT:1` | Envía `BIEN` al ESP32 (`E_OK`). |
| `caregiverSignWatch` | Cuidador | `0` | Reproduce el video de la seña en LSC con controles de **reproducción lenta** (`isSlowMode`) y **replay**. |
| `caregiverSignValidating` | Ambos | `VALIDAR` | Arma botones verde/rojo en ESP32 y activa pulso háptico cada **1.8 s** (`AppHaptics.startValidationLoop()`). |
| `caregiverSignApproved` | Cuidador | `0` | Botón verde (`BIEN`) -> `E_OK` + háptica de aprobación. Botón rojo (`MAL`) -> `E_ERROR` y regresa a `caregiverSignWatch`. |
| `childTurnHandoff` | Transición | `0` | Indica pasar el teléfono/turno al niño. |
| `childSpell` | Niño | `SLOT:2` | Escanea tarjetas NFC del mazo **Abecedario (`ABC`)** (ignora `DT`). Evalúa coincidencia exacta (`Á ≠ A`, `Ñ ≠ N`). |
| `childSpellError` / `Success` | Niño | `SLOT:2` | Dispara `MAL` (`E_ERROR`) o `BIEN` (`E_OK`) en la caja. |
| `childWhiteboard` | Niño | `0` | El niño escribe manualmente la palabra en el tablero físico. |
| `childWhiteboardValidating` | Cuidador | `VALIDAR` | Arma botones ESP32 + loop háptico 1.8 s para que el cuidador valide la escritura del niño. |
| `childWhiteboardApproved` | Ambos | `0` | Si fue `BIEN` y quedan palabras, avanza a la siguiente; en la **palabra 5**, dispara `WIN` (`E_VICTORIA`) y guarda en `POST /api/progress/level-complete`. |
| `levelComplete` | Resumen | `0` | Muestra insignias y recompensas de avatar recién desbloqueadas. |

### 2.2 Modo Repaso (`ReviewSessionNotifier`)

- **Requisito:** Haber completado al menos 1 nivel en Modo Enseñanza (`reviewUnlocked`).
- **Diferencias clave:** Baraja las 5 palabras del nivel (`shuffle`), **ignora tarjetas NFC**, usa solo `hardwareMode: '0'` y `'VALIDAR'`, y registra puntajes separados de LSC (`reviewLscCorrect`) y español escrito (`reviewSpanishCorrect`) en `POST /api/progress/review-session`.

### 2.3 Lector NFC, Simulador Integrado y Sincronización ESP32

- **Lector NFC Android (`PhoneNfcReader`):** Lee tags ISO14443 / ISO15693 con registro NDEF `PE:<LETRA>:<DT|ABC>` (soporta tildes precompuestas y descompuestas `U+0301`). Además de alimentar la sesión local, emite `{"evt":"NFC",...}` a `/ws/box-default`.
- **Simulador de Hardware (`HardwareSimulatorSheet`):** Panel desplegable inferior dentro de la sesión que permite jugar sin caja física ni tarjetas NFC (botones virtuales `BIEN`/`MAL`, teclado de tarjetas `DT`/`ABC` sugeridas o alfabeto completo A–Z + ÁÉÍÓÚ, autocompletar, botón `PING`, reconexión y visor de los últimos 20 logs WS).
- **Resiliencia WebSocket (`BoxHardwareNotifier`):** Reconecta cada `4 s` ante cortes, envía `PING` cada `8 s` (timeout `3.5 s`, marca desconectado tras 2 fallos o en chequeo inicial) y reenvía automáticamente su `_mode` cuando la caja emite `READY` o reporta un modo distinto en `PONG`. Al salir de la sesión llama `stopHeartbeat()` para que el Durable Object hiberne sin costo.

---

## 3. Catálogo Pedagógico y Sistema de Gamificación

Definido en [word_catalog.dart](../apps/mobile/lib/features/teaching/domain/word_catalog.dart) y evaluado en servidor en [progress.ts](../apps/api/src/lib/progress.ts):

### 3.1 Planetas, Niveles y Palabras (3 Planetas · 15 Niveles · 75 Palabras)

| Orden | ID / Planeta | Desbloqueo | Niveles (5 palabras c/u) |
| :---: | :--- | :--- | :--- |
| 1 | `familia` — **Planeta Hogar** | Abierto desde el inicio | 1: Mamá, papá y bebé · 2: Hermanos y abuelos · 3: Familia cercana · 4: Familia extendida · 5: Misión Familiar |
| 2 | `tiempo` — **Planeta Tiempo** | Completar 5/5 niveles de Hogar | 1: El día y la noche · 2: Momentos del día · 3: Días entre semana · 4: Calendario estelar · 5: Misión del Tiempo |
| 3 | `emocion` — **Planeta Emoción** | Completar 5/5 niveles de Tiempo | 1: Primeras emociones · 2: Sentir y expresar · 3: Cuidar el corazón · 4: Emociones profundas · 5: Misión Emoción |

Dentro de cada planeta, los niveles se desbloquean en orden estricto (`1 -> 2 -> 3 -> 4 -> 5`).

### 3.2 Las 9 Insignias

| ID | Condición para Desbloquear | Meta |
| :--- | :--- | :---: |
| `primer_contacto` | Completar el primer nivel de enseñanza | `1` nivel |
| `en_orbita` | Completar 3 niveles en un mismo planeta | `3` niveles |
| `alienigena_experto` | Aciertos LSC acumulados en Modo Repaso | `5` aciertos |
| `territorio_lunar` | Aciertos de español escrito acumulados en Modo Repaso | `5` aciertos |
| `estrella_gemela` | Completar 1 planeta entero (5 niveles) | `1` planeta |
| `ojo_de_cometa` | Completar 3 niveles consecutivos sin usar pistas | `3` seguidos |
| `astronauta_veterano` | Completar 2 planetas enteros | `2` planetas |
| `despegue` | Corregir al menos 3 palabras dentro de un mismo nivel | `3` palabras |
| `explorador_cosmico` | Completar los 3 planetas (15 niveles / 75 palabras) | `3` planetas |

### 3.3 Rachas y Recompensas de Avatar

- **Racha diaria (`streakDays`):** Calculada en UTC (`YYYY-MM-DD`) sobre `activityDates`; mantiene la racha si hubo actividad hoy o ayer.
- **Recompensas de avatar (`AVATAR_REWARDS_BY_LEVEL`):** Cada nivel total completado del `1` al `15` desbloquea entre 3 y 4 ítems cosméticos (`hair`, `backHair`, `eyes`, `mouth`, `outfit`, `bottom`, `shoes`, `accessory`) utilizables en la pantalla de personalización para ambos personajes.

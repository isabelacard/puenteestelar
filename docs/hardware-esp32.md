# Módulo Hardware Arduino / ESP32 — Caja Puente Estelar

Documentación técnica completa del firmware [caja-esp32.ino](../firmware/caja-esp32/caja-esp32.ino), su electrónica, lógica de señales de los 16 LEDs, animaciones no bloqueantes, conectividad WiFi/WebSocket y puente serial (los diagramas están disponibles en PNG y como fuentes vectoriales editables en [docs/diagrams/svg/](./diagrams/svg/)).

> **Principio rector del diseño:** *La app Flutter es la fuente de verdad.* La caja ESP32 no almacena reglas del juego ni decide respuestas: únicamente ejecuta el **Modo** estable vigente y superpone **Efectos** visuales puntuales cuando la app lo ordena, reportando pulsaciones de botones solo cuando está armada en modo `VALIDAR`.

---

## 1. Esquema Electrónico y Pinout GPIO

![Esquema Electrónico y Pinout ESP32](./diagrams/03_esquema_electronico_esp32.png)

### 1.1 Tabla Completa de Pines (ESP32 DevKit v1)

| Grupo / Función | Índice / Nombre | Pin GPIO | Tipo en Código | Polaridad / Conexión |
| :--- | :--- | :---: | :--- | :--- |
| **SEL1** (Azules — Mazo Cuidador `DT`) | `SEL1_PINS[0]` | `25` | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **SEL1** (Azules — Mazo Cuidador `DT`) | `SEL1_PINS[1]` | `13` | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **SEL1** (Azules — Mazo Cuidador `DT`) | `SEL1_PINS[2]` | `4` | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **SEL1** (Azules — Mazo Cuidador `DT`) | `SEL1_PINS[3]` | `5`\* | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **SEL2** (Azules — Mazo Niño `ABC`) | `SEL2_PINS[0]` | `26` | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **SEL2** (Azules — Mazo Niño `ABC`) | `SEL2_PINS[1]` | `23` | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **SEL2** (Azules — Mazo Niño `ABC`) | `SEL2_PINS[2]` | `2`\* | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **SEL2** (Azules — Mazo Niño `ABC`) | `SEL2_PINS[3]` | `15`\* | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **OK_PINS** (Verdes — Veredicto `BIEN`) | `OK_PINS[0]` | `27` | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **OK_PINS** (Verdes — Veredicto `BIEN`) | `OK_PINS[1]` | `22` | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **OK_PINS** (Verdes — Veredicto `BIEN`) | `OK_PINS[2]` | `21` | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **OK_PINS** (Verdes — Veredicto `BIEN`) | `OK_PINS[3]` | `19` | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **NO_PINS** (Rojos — Veredicto `MAL` / Reset) | `NO_PINS[0]` | `14` | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **NO_PINS** (Rojos — Veredicto `MAL` / Reset) | `NO_PINS[1]` | `18` | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **NO_PINS** (Rojos — Veredicto `MAL` / Reset) | `NO_PINS[2]` | `17` | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **NO_PINS** (Rojos — Veredicto `MAL` / Reset) | `NO_PINS[3]` | `16` | `OUTPUT` | `GPIO -> R(220–330 Ω) -> Ánodo LED -> GND` |
| **BTN_OK** (Botón Verde `BIEN`) | `BTN_OK` | `32` | `INPUT_PULLUP` | `GPIO 32 <-> Pulsador NA <-> GND` (Active LOW) |
| **BTN_NO** (Botón Rojo `MAL`) | `BTN_NO` | `33` | `INPUT_PULLUP` | `GPIO 33 <-> Pulsador NA <-> GND` (Active LOW) |

### 1.2 Consideraciones Eléctricas y Lista de Materiales (BOM)

- **Microcontrolador:** 1× placa ESP32 DevKit (lógica `3.3 V`, UART `115200` baud, memoria NVS interna).
- **LEDs (16 unidades):** 8× LEDs azules (`SEL1` + `SEL2`), 4× LEDs verdes (`OK_PINS`), 4× LEDs rojos (`NO_PINS`).
- **Resistencias (16 unidades):** `220 Ω` a `330 Ω` (1/4 W) en serie con cada LED para limitar corriente a ~2–6 mA por pin (pico total estimado ~65–95 mA cuando los 16 LEDs encienden simultáneamente durante `E_BOOT`, dentro del margen seguro del regulador `3.3 V` alimentado por USB `5 V`).
- **Pulsadores (2 unidades):** Momentáneos normalmente abiertos (NA) conectados entre el GPIO y `GND` sin resistencias externas gracias a `INPUT_PULLUP`.
- **\*Pines Strapping (`GPIO 2`, `GPIO 5`, `GPIO 15`):** Intervienen en el arranque del ESP32. Usar resistencias `≥ 220 Ω` hacia `GND` (nunca conectar cargas bajas o condensadores directos que fuercen niveles lógicos indebidos en boot). En particular `GPIO 2` en algunas placas comparte el LED azul integrado de la placa.

---

## 2. Cronograma Digital y Lógica de Señales LED (16 Canales)

![Cronograma Digital y Lógica de Señales LED](./diagrams/04_esquema_leds_y_animaciones.png)

### 2.1 Modos Estables (`enum Modo` — función `pintarModo`)

| Modo | Comando(s) | Slot | Comportamiento Visual |
| :--- | :--- | :---: | :--- |
| **`M_ESPERA`** | `0`, `IDLE`, `ESPERA`, `MODO:ESPERA` | `0` | **Con WS conectado:** Ola secuencial continua por los 8 LEDs azules (`SEL1[0..3]` luego `SEL2[0..3]`), cambiando cada **140 ms**.<br>**Sin WS (buscando WiFi/servidor):** Parpadea solo `SEL1[0]` (GPIO 25) cada **500 ms**.<br>**Sin WS (Portal WiFiManager abierto):** Parpadean los 8 azules juntos cada **500 ms**. |
| **`M_GUIA`** | `1`, `SLOT:1`, `MODO:1`, `MODO:GUIA` | `1` | 4 LEDs azules de `SEL1` encendidos fijos (indica tomar tarjetas del **Mazo Dactilológico**). |
| **`M_NINO`** | `2`, `SLOT:2`, `MODO:2`, `MODO:NINO` | `2` | 4 LEDs azules de `SEL2` encendidos fijos (indica tomar tarjetas del **Mazo Abecedario**). |
| **`M_VALIDAR`** | `VALIDAR`, `MODO:VALIDAR` | `0` | **Botones armados:** Alterna los 4 verdes `OK` y los 4 rojos `NO` cada **600 ms** invitando a calificar.<br>**Tras pulsar (esperando veredicto):** Verdes y rojos parpadean juntos rápido cada **120 ms** hasta que llegue `BIEN`/`MAL` o pasen `4000 ms` de rearme. |

### 2.2 Efectos One-Shot (`enum Efecto` — función `pintarEfecto`)

Toda animación se calcula por diferencias de `millis()` sin usar `delay()`, de modo que el WebSocket, el puerto Serial y el debounce de botones nunca se bloquean.

| Efecto | Disparador | Duración | Secuencia Exacta |
| :--- | :--- | :---: | :--- |
| **`E_BOOT`** | Arranque en `setup()` | ~`1680 ms` | Enciende progresivamente los 16 LEDs (`80 ms` por LED = `1280 ms`), luego parpadean todos `400 ms` (`100 ms` ON/OFF) y al finalizar emite `{"evt":"READY","slots":2}`. |
| **`E_TRANSICION`** | Al entrar a `M_GUIA` o `M_NINO` | `600 ms` | Parpadea el selector activo (`SEL1` o `SEL2`) cada `100 ms` (3 destellos) antes de quedar fijo. |
| **`E_OK`** | `BIEN` / `OK` | `1800 ms` | Mantiene encendido el selector activo si aplica, sube en cascada `OK[0..3]` (`120 ms` por nivel = `480 ms`) y parpadea los 4 verdes cada `220 ms` hasta `1800 ms`. |
| **`E_ERROR`** | `MAL` / `NO` / `ERR` | `1800 ms` | Alterna pares cruzados rojos (`NO[0,2]` vs `NO[1,3]`) cada `150 ms` durante `1200 ms`, luego los deja los 4 fijos hasta `1800 ms`. |
| **`E_VICTORIA`** | `WIN` / `VICTORIA` | `2400 ms` | Ruleta de 12 LEDs (`SEL1[0..3] -> SEL2[0..3] -> OK[3..0]`) avanzando cada `80 ms` durante `1920 ms`, seguida de los 12 LEDs encendidos fijos hasta `2400 ms`. |
| **`E_TEST`** | `TEST` | `2400 ms` | Recorre los 16 LEDs uno por uno (`150 ms` cada LED) para comprobar soldaduras/cableado; al terminar emite `{"evt":"TEST_OK"}`. |

> **Prioridad de efectos:** Si la app cambia el `Modo` mientras un efecto (`E_OK`, `E_ERROR`, `E_VICTORIA`, etc.) está corriendo, el efecto **no se corta**; al terminar, la caja pinta automáticamente el nuevo modo vigente.

---

## 3. Máquina de Estados, Botones y Protocolo

![Máquina de Estados del Firmware ESP32](./diagrams/05_maquina_estados_esp32.png)

### 3.1 Lógica de Botones y Seguridad

- **Debounce:** `DEBOUNCE_MS = 45` ms por software en `botonPresionado()`, detectando flanco descendente (`estable == LOW`).
- **Armado exclusivo en `M_VALIDAR`:** Si se pulsa `BTN_OK` o `BTN_NO` en `M_ESPERA`, `M_GUIA` o `M_NINO`, el firmware registra `# boton ignorado en modo <MODO>` por Serial y no envía eventos a la app.
- **Anti-doble pulsación + Rearme:** Al pulsar en `M_VALIDAR`, `botonesArmados` pasa a `false` para evitar dobles envíos mientras la app procesa. Si la app no responde con un veredicto o nuevo modo tras `REARME_MS = 4000` ms, se rearma automáticamente para no dejar la caja bloqueada.

### 3.2 Contrato de Comandos y Eventos

#### Comandos Entrantes (WebSocket `{"type":"esp32_cmd","cmd":"..."}` o Serial `115200` baud)

| Comando(s) | Acción en Firmware |
| :--- | :--- |
| `0`, `IDLE`, `ESPERA`, `MODO:ESPERA` | Cambia a `M_ESPERA` y emite `{"evt":"SLOT","val":0,"modo":"ESPERA"}`. |
| `1`, `SLOT:1`, `MODO:1`, `MODO:GUIA` | Cambia a `M_GUIA`, dispara `E_TRANSICION` y emite `{"evt":"SLOT","val":1,"modo":"GUIA"}`. |
| `2`, `SLOT:2`, `MODO:2`, `MODO:NINO` | Cambia a `M_NINO`, dispara `E_TRANSICION` y emite `{"evt":"SLOT","val":2,"modo":"NINO"}`. |
| `VALIDAR`, `MODO:VALIDAR` | Cambia a `M_VALIDAR`, arma botones y emite `{"evt":"SLOT","val":0,"modo":"VALIDAR"}`. |
| `BIEN`, `OK` | Desarma botones e inicia `E_OK`. |
| `MAL`, `NO`, `ERR` | Desarma botones e inicia `E_ERROR`. |
| `WIN`, `VICTORIA` | Inicia `E_VICTORIA`. |
| `TEST` | Inicia `E_TEST` (al concluir emite `TEST_OK`). |
| `PING` | Responde inmediatamente `{"evt":"PONG","slot":<0|1|2>,"modo":"<MODO>"}`. |

#### Eventos Salientes (Serial + WebSocket si `wsConectado`)

- `{"evt":"READY","slots":2}` — Al concluir `E_BOOT` y al conectar el WebSocket (`WStype_CONNECTED`). Al recibirlo, la app reenvía automáticamente su modo actual (`_mode`).
- `{"evt":"SLOT","val":1,"modo":"GUIA"}` — Confirmación de cambio de modo.
- `{"evt":"BTN","res":"BIEN","slot":0}` o `{"evt":"BTN","res":"MAL","slot":0}` — Pulsación válida en `M_VALIDAR`.
- `{"evt":"PONG","slot":0,"modo":"VALIDAR"}` — Respuesta de diagnóstico/keepalive (la app envía `PING` cada 8 s durante sesiones activas).
- `{"evt":"TEST_OK"}` — Fin de rutina de diagnóstico de los 16 LEDs.
- Líneas que inician con `#` — Logs de diagnóstico solo por puerto Serial (ignorados por [esp32-bridge.mjs](../scripts/esp32-bridge.mjs)).

---

## 4. Conectividad WiFi, NVS y Borrado de Red

- **Servidor por defecto:** `wss://puenteestelar-api.danielmax547.workers.dev/ws/box-default`.
- **Persistencia:** Usa `Preferences` (namespace `"caja"`, clave `"servidor"`) y la memoria interna de `WiFiManager`.
- **Reconexión y Heartbeat WS:** `ws.setReconnectInterval(3000)` y `ws.enableHeartbeat(15000, 3000, 2)`.
- **Cómo cambiar o borrar la red WiFi guardada:**
  1. **En reposo (`M_ESPERA`, sin efecto activo):** Mantén pulsados **`BTN_OK` + `BTN_NO` simultáneamente durante 8 segundos** (`BORRADO_MS = 8000`). Los 4 LEDs rojos se irán encendiendo uno a uno como cuenta atrás (`pintarCuentaBorrado`); al llegar a 8 s parpadean 6 veces, borran `WiFiManager` y reinician abriendo el portal `PuenteEstelar-Caja`. Soltar antes cancela el borrado. Durante el juego (`M_GUIA`, `M_NINO`, `M_VALIDAR`) está deshabilitado.
  2. **Al encender:** Mantén ambos botones pulsados mientras energizas el ESP32 (`setup()` ejecuta `wm.resetSettings()`).

---

## 5. Tarjetas NFC y Bridge USB Serial

### 5.1 Formato de Tarjetas NFC (`PhoneNfcReader`)

Aunque las tarjetas se escanean con la antena NFC del teléfono Android ([phone_nfc_reader.dart](../apps/mobile/lib/features/teaching/data/phone_nfc_reader.dart)), pertenecen al ecosistema físico de la caja:

- **Estándar:** Tags NFC ISO 14443 / ISO 15693 con registro **NDEF Text**.
- **Formato obligatorio:** `PE:<LETRA>:<MAZO>` (insensible a mayúsculas, tolera tildes precompuestas o descompuestas U+0301).
  - `<LETRA>`: `A`–`Z`, `Ñ`, `Á`, `É`, `Í`, `Ó`, `Ú`.
  - `<MAZO>`: **`DT`** (Mazo 1 Dactilológico — Turno Cuidador) o **`ABC`** (Mazo 2 Abecedario — Turno Niño).
- **Antirrebote:** Ignora lecturas repetidas de la misma tarjeta dentro de `1500 ms`.
- **Reenvío en red:** El teléfono emite `{"evt":"NFC","char":"<LETRA>","deck":"<DT|ABC>"}` a la sala WebSocket para que clientes Web/espectadores reciban la misma tarjeta.

### 5.2 Bridge Local USB Serial (`scripts/esp32-bridge.mjs`)

Útil para pruebas con el ESP32 conectado por USB al PC sin usar WiFi en el microcontrolador:

```powershell
# Instalar serialport temporalmente (si aplica)
Remove-Item Env:npm_config_allow_scripts -ErrorAction SilentlyContinue
npm install --no-save serialport

# Ejecutar bridge hacia wrangler dev local
node scripts/esp32-bridge.mjs --port COM3 --baud 115200 --ws ws://127.0.0.1:8787/ws/box-default
```

---

## 6. Compilación y Flasheo en Arduino IDE

1. Instalar soporte de placas **ESP32 by Espressif Systems** en Gestor de Placas.
2. En **Programa > Incluir Librería > Administrar Bibliotecas**, instalar:
   - **`WiFiManager`** (de *tzapu*).
   - **`WebSockets`** (de *Markus Sattler / Links2004*).
3. Abrir [firmware/caja-esp32/caja-esp32.ino](../firmware/caja-esp32/caja-esp32.ino), seleccionar tu placa (`ESP32 Dev Module`) y puerto `COMx`.
4. Subir el sketch y abrir el Monitor Serie a **`115200` baud** (`NL & CR`). Puedes probar los LEDs de inmediato enviando `TEST`, `1`, `VALIDAR`, `WIN`, `0`.

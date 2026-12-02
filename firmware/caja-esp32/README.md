# Firmware Caja ESP32 — Puente Estelar

Controlador IoT para la caja física de **Puente Estelar** ([caja-esp32.ino](./caja-esp32.ino)).

> Documentación completa (esquema electrónico, cronograma de LEDs, máquina de estados, WiFiManager y bridge): ver [docs/hardware-esp32.md](../../docs/hardware-esp32.md).

## Librerías requeridas (Arduino IDE)

Instalar desde **Programa > Incluir Librería > Administrar Bibliotecas**:
- `WiFiManager` (tzapu)
- `WebSockets` (Markus Sattler / Links2004)

## Pinout Resumido (ESP32 DevKit)

| Grupo | Pines GPIO | Función |
| :--- | :--- | :--- |
| `SEL1_PINS` (4 LEDs azules) | `25, 13, 4, 5` | Mazo 1 Dactilológico (Cuidador, `SLOT:1`) |
| `SEL2_PINS` (4 LEDs azules) | `26, 23, 2, 15` | Mazo 2 Abecedario (Niño, `SLOT:2`) |
| `OK_PINS` (4 LEDs verdes) | `27, 22, 21, 19` | Veredicto `BIEN` / Invitación validar |
| `NO_PINS` (4 LEDs rojos) | `14, 18, 17, 16` | Veredicto `MAL` / Cuenta atrás borrado WiFi |
| `BTN_OK` / `BTN_NO` | `32` / `33` | Botones físicos a `GND` (`INPUT_PULLUP`, debounce 45 ms) |

*(Cada LED requiere resistencia limitadora de `220–330 Ω` hacia `GND`.)*

## Pruebas Rápidas por Monitor Serie (`115200` baud)

Enviar cualquiera de estos comandos seguidos de salto de línea:
- `TEST` — Barrido secuencial de los 16 LEDs (`TEST_OK` al terminar).
- `1` / `2` / `0` — Cambia entre `M_GUIA`, `M_NINO` y `M_ESPERA`.
- `VALIDAR` — Activa botones físicos (`BTN_OK` / `BTN_NO`).
- `BIEN` / `MAL` / `WIN` — Reproduce efectos de acierto, error o victoria.
- `PING` — Responde JSON con el estado actual (`slot` y `modo`).

## Portal WiFi y Reset de Red

- **Primera conexión:** Conéctate al WiFi **`PuenteEstelar-Caja`** (clave **`puente123`**) para elegir tu red WiFi y la URL `ws://` o `wss://` del servidor.
- **Olvidar red guardada:** En modo espera (ola azul), mantén pulsados ambos botones (`BTN_OK` + `BTN_NO`) durante **8 segundos** (los 4 LEDs rojos cuentan el progreso), o mantenlos pulsados al encender la placa.

# Documentación Técnica — Puente Estelar

Centro de documentación del monorepo **Puente Estelar** (App Flutter Android/Web, API Hono en Cloudflare Workers + D1 + Durable Objects y módulo físico Arduino/ESP32 con tarjetas NFC).

---

## Índice de Documentos

| Documento | Contenido | Diagramas incluidos |
| :--- | :--- | :--- |
| [Arquitectura e Infraestructura](./arquitectura-e-infraestructura.md) | Stack Cloudflare Free Tier, topologías de red, variables de entorno, desarrollo local y despliegue | `01`, `02` |
| [Módulo Hardware Arduino / ESP32](./hardware-esp32.md) | Pinout GPIO, esquema electrónico CAD, cronograma lógico de 16 LEDs, animaciones `millis()`, WiFiManager, NFC y protocolo WS/Serial | `03`, `04`, `05` |
| [Guía Rápida del Firmware](../firmware/caja-esp32/README.md) | Resumen de pines, librerías Arduino IDE y comandos de prueba rápida junto al código `.ino` | — |
| [Backend, Base de Datos y API](./backend-api-y-datos.md) | Esquema D1 (Drizzle ORM), SQLite del Durable Object, endpoints REST/WS, seguridad criptográfica y correos Brevo | `07` |
| [Funcionalidades, Flujos y App Flutter](./funcionalidades-y-flujos.md) | Modo Enseñanza, Modo Repaso, lector NFC, simulador de hardware, catálogo de 75 palabras, insignias y avatares | `06`, `08` |
| [Contexto del Proyecto](./context.md) | Estado vivo del repositorio, gotchas de Windows/OneDrive y comandos diarios | — |

---

## Galería de Diagramas Técnicos (SVG + PNG vía Playwright)

Todos los gráficos se generan en SVG puro editable ([docs/diagrams/svg/](./diagrams/svg/)) y se renderizan a PNG 2x (`docs/diagrams/*.png`) mediante:

```powershell
python scripts/generate_docs_diagrams.py
```

| # | Diagrama | Descripción |
| :---: | :--- | :--- |
| 01 | [01_infraestructura_cloud.png](./diagrams/01_infraestructura_cloud.png) | Arquitectura general: clientes Flutter, ESP32, Cloudflare Edge (Workers, D1, Durable Objects) y Brevo |
| 02 | [02_topologia_red.png](./diagrams/02_topologia_red.png) | Topologías de red: Producción TLS, Portal Cautivo AP (`PuenteEstelar-Caja`) y Desarrollo Local (`adb reverse`, USB Bridge) |
| 03 | [03_esquema_electronico_esp32.png](./diagrams/03_esquema_electronico_esp32.png) | Plano esquemático estilo KiCad y pinout del ESP32 (16 LEDs con R `220–330 Ω` + 2 pulsadores `INPUT_PULLUP`) |
| 04 | [04_esquema_leds_y_animaciones.png](./diagrams/04_esquema_leds_y_animaciones.png) | Cronograma de analizador lógico digital para los 4 bancos LED (`SEL1`, `SEL2`, `OK`, `NO`) en `millis()` |
| 05 | [05_maquina_estados_esp32.png](./diagrams/05_maquina_estados_esp32.png) | Statechart UML del firmware (`M_ESPERA`, `M_GUIA`, `M_NINO`, `M_VALIDAR`), efectos superpuestos y contrato JSON |
| 06 | [06_flujo_sesion_ensenanza.png](./diagrams/06_flujo_sesion_ensenanza.png) | Diagrama de secuencia UML para Modo Enseñanza (`15` `TeachingStep`) y Modo Repaso (`10` `ReviewStep`) |
| 07 | [07_modelo_datos_y_api.png](./diagrams/07_modelo_datos_y_api.png) | Modelo Entidad-Relación Crow's Foot (Cloudflare D1 + `room_messages`) y tabla de endpoints y seguridad |
| 08 | [08_arquitectura_app_flutter.png](./diagrams/08_arquitectura_app_flutter.png) | Capas Flutter, árbol de decisión `GoRouter` y sistema de planetas, `9` insignias y recompensas |

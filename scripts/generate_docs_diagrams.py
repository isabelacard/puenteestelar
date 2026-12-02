"""Generador de diagramas técnicos de Puente Estelar en SVG puro + Playwright.

Genera 8 fuentes vectoriales en `docs/diagrams/svg/*.svg` y sus correspondientes
renders PNG a 2x en `docs/diagrams/*.png` usando Chromium/Edge sin Matplotlib.

Uso:
    python scripts/generate_docs_diagrams.py
"""

from __future__ import annotations

from html import escape
from pathlib import Path
from playwright.sync_api import sync_playwright

ROOT_DIR = Path(__file__).resolve().parent.parent
PNG_DIR = ROOT_DIR / "docs" / "diagrams"
SVG_DIR = PNG_DIR / "svg"

FONT_UI = "'Segoe UI', 'Bahnschrift', Arial, sans-serif"
FONT_MONO = "'Consolas', 'Ubuntu Mono', monospace"

# Paleta editorial sobria + acentos funcionales
INK = "#111827"
INK_2 = "#374151"
MUTED = "#6B7280"
LINE = "#D1D5DB"
LINE_DARK = "#94A3B8"
SURFACE = "#F8FAFC"
BG = "#FFFFFF"

ACC_BLUE = "#1D4ED8"
ACC_TEAL = "#0F766E"
ACC_AMBER = "#B45309"

# Colores físicos LED / KiCad
LED_BLUE = "#2563EB"
LED_CYAN = "#0284C7"
LED_GREEN = "#16A34A"
LED_RED = "#DC2626"

KICAD_BG = "#FFFFFF"
KICAD_COMP_FILL = "#FFFDF5"
KICAD_COMP_STROKE = "#881337"
KICAD_WIRE = "#15803D"
KICAD_LABEL = "#1E3A8A"


def esc(val: object) -> str:
    return escape(str(val), quote=True)


class SvgBuilder:
    """Constructor ligero de documentos SVG limpios y precisos."""

    def __init__(self, width: int, height: int, bg: str = BG):
        self.w = width
        self.h = height
        self.bg = bg
        self.defs: list[str] = []
        self.elements: list[str] = []
        self._markers: set[str] = set()

    def add(self, raw: str) -> None:
        self.elements.append(raw)

    def add_def(self, raw: str) -> None:
        self.defs.append(raw)

    def ensure_arrow_marker(self, color: str) -> str:
        mid = f"arr_{color.lstrip('#').lower()}"
        if mid not in self._markers:
            self._markers.add(mid)
            self.add_def(
                f'<marker id="{mid}" viewBox="0 0 10 10" refX="8.8" refY="5" '
                f'markerWidth="7" markerHeight="7" orient="auto-start-reverse">'
                f'<path d="M 1 1.5 L 9 5 L 1 8.5 z" fill="{color}"/></marker>'
            )
        return mid

    def add_dot_grid(self, step: int = 24, color: str = "#E2E8F0") -> None:
        self.add_def(
            f'<pattern id="dotgrid" width="{step}" height="{step}" patternUnits="userSpaceOnUse">'
            f'<circle cx="1.5" cy="1.5" r="1.1" fill="{color}"/></pattern>'
        )
        self.add(f'<rect x="0" y="0" width="{self.w}" height="{self.h}" fill="url(#dotgrid)"/>')

    def add_header(self, doc_id: str, title: str, subtitle: str) -> None:
        self.add(
            f'<text x="40" y="42" font-family="{FONT_UI}" font-size="22" '
            f'font-weight="700" fill="{INK}">{esc(title)}</text>'
        )
        self.add(
            f'<text x="40" y="66" font-family="{FONT_UI}" font-size="12.5" '
            f'fill="{MUTED}">{esc(subtitle)}</text>'
        )
        # Tag técnico derecha
        self.add(
            f'<rect x="{self.w - 178}" y="22" width="138" height="26" rx="4" '
            f'fill="{SURFACE}" stroke="{LINE_DARK}" stroke-width="1"/>'
        )
        self.add(
            f'<text x="{self.w - 109}" y="39" font-family="{FONT_MONO}" font-size="11.5" '
            f'font-weight="700" fill="{INK_2}" text-anchor="middle">{esc(doc_id)}</text>'
        )
        self.add(
            f'<line x1="40" y1="84" x2="{self.w - 40}" y2="84" '
            f'stroke="{LINE}" stroke-width="1.2"/>'
        )

    def add_footer(self, note: str = "Puente Estelar · Documentación de Ingeniería") -> None:
        self.add(
            f'<text x="{self.w - 40}" y="{self.h - 14}" font-family="{FONT_MONO}" '
            f'font-size="10.5" fill="{MUTED}" text-anchor="end">{esc(note)}</text>'
        )

    def rect(
        self,
        x: float,
        y: float,
        w: float,
        h: float,
        fill: str = "#FFFFFF",
        stroke: str = LINE_DARK,
        sw: float = 1.2,
        rx: float = 6,
        dashed: str = "",
    ) -> None:
        dash_attr = f' stroke-dasharray="{dashed}"' if dashed else ""
        self.add(
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" '
            f'fill="{fill}" stroke="{stroke}" stroke-width="{sw}"{dash_attr}/>'
        )

    def text(
        self,
        x: float,
        y: float,
        txt: str,
        size: float = 12,
        color: str = INK,
        weight: str = "400",
        mono: bool = False,
        anchor: str = "start",
    ) -> None:
        ff = FONT_MONO if mono else FONT_UI
        self.add(
            f'<text x="{x}" y="{y}" font-family="{ff}" font-size="{size}" '
            f'font-weight="{weight}" fill="{color}" text-anchor="{anchor}">{esc(txt)}</text>'
        )

    def ortho_arrow(
        self,
        points: list[tuple[float, float]],
        color: str = INK_2,
        sw: float = 1.6,
        dashed: str = "",
        arrow_end: bool = True,
        arrow_start: bool = False,
        label: str = "",
        label_pos: tuple[float, float] | None = None,
        label_mono: bool = True,
    ) -> None:
        mid = self.ensure_arrow_marker(color)
        pts_str = " ".join(f"{px},{py}" for px, py in points)
        dash_attr = f' stroke-dasharray="{dashed}"' if dashed else ""
        me = f' marker-end="url(#{mid})"' if arrow_end else ""
        ms = f' marker-start="url(#{mid})"' if arrow_start else ""
        self.add(
            f'<polyline points="{pts_str}" fill="none" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linejoin="round"{dash_attr}{me}{ms}/>'
        )
        if label:
            lx, ly = label_pos if label_pos else points[len(points) // 2]
            w_est = max(48, len(label) * 6.8 + 14)
            self.add(
                f'<rect x="{lx - w_est / 2}" y="{ly - 10}" width="{w_est}" height="20" '
                f'rx="4" fill="#FFFFFF" stroke="{color}" stroke-width="0.9"/>'
            )
            ff = FONT_MONO if label_mono else FONT_UI
            self.add(
                f'<text x="{lx}" y="{ly + 3.5}" font-family="{ff}" font-size="10.2" '
                f'font-weight="700" fill="{color}" text-anchor="middle">{esc(label)}</text>'
            )

    def icon(self, kind: str, x: float, y: float, color: str = ACC_BLUE) -> None:
        """Dibuja un ícono vectorial de 22x22."""
        g = [f'<g transform="translate({x},{y})" stroke="{color}" stroke-width="1.6" fill="none" stroke-linecap="round" stroke-linejoin="round">']
        if kind == "phone":
            g.append('<rect x="5" y="1.5" width="12" height="19" rx="2"/>')
            g.append('<line x1="9" y1="17.5" x2="13" y2="17.5"/>')
        elif kind == "web":
            g.append('<rect x="1.5" y="3" width="19" height="16" rx="2"/>')
            g.append('<line x1="1.5" y1="7.5" x2="20.5" y2="7.5"/>')
            g.append('<circle cx="4.5" cy="5.2" r="0.6" fill="' + color + '"/>')
            g.append('<circle cx="7.2" cy="5.2" r="0.6" fill="' + color + '"/>')
        elif kind == "chip":
            g.append('<rect x="5.5" y="5.5" width="11" height="11" rx="1.5"/>')
            for d in (8, 11, 14):
                g.append(f'<line x1="{d}" y1="2" x2="{d}" y2="5.5"/>')
                g.append(f'<line x1="{d}" y1="16.5" x2="{d}" y2="20"/>')
                g.append(f'<line x1="2" y1="{d}" x2="5.5" y2="{d}"/>')
                g.append(f'<line x1="16.5" y1="{d}" x2="20" y2="{d}"/>')
        elif kind == "cloud":
            g.append('<path d="M6 17h10.5a3.5 3.5 0 0 0 .5-6.96A5 5 0 0 0 7.2 8.2 4 4 0 0 0 6 17z"/>')
        elif kind == "db":
            g.append('<ellipse cx="11" cy="5.5" rx="7.5" ry="2.8"/>')
            g.append('<path d="M3.5 5.5v11c0 1.55 3.36 2.8 7.5 2.8s7.5-1.25 7.5-2.8v-11"/>')
            g.append('<path d="M3.5 11c0 1.55 3.36 2.8 7.5 2.8s7.5-1.25 7.5-2.8"/>')
        elif kind == "bolt":
            g.append('<polygon points="12.5,2 4.5,12.5 11,12.5 9.5,20 17.5,9.5 11,9.5" fill="none"/>')
        elif kind == "mail":
            g.append('<rect x="2" y="4.5" width="18" height="13" rx="2"/>')
            g.append('<polyline points="2.5,5 11,12 19.5,5"/>')
        elif kind == "nfc":
            g.append('<rect x="2.5" y="4" width="8" height="14" rx="1.5"/>')
            g.append('<path d="M13 8.5a4.5 4.5 0 0 1 0 5"/>')
            g.append('<path d="M16 6a8 8 0 0 1 0 10"/>')
        elif kind == "terminal":
            g.append('<rect x="2" y="3.5" width="18" height="15" rx="2"/>')
            g.append('<polyline points="6,9 9.5,11.5 6,14"/>')
            g.append('<line x1="11.5" y1="14" x2="16" y2="14"/>')
        elif kind == "router":
            g.append('<rect x="2" y="13" width="18" height="6" rx="1.5"/>')
            g.append('<line x1="6.5" y1="13" x2="6.5" y2="6.5"/>')
            g.append('<line x1="15.5" y1="13" x2="15.5" y2="6.5"/>')
            g.append('<path d="M4.5 5a3 3 0 0 1 4 0"/>')
            g.append('<path d="M13.5 5a3 3 0 0 1 4 0"/>')
        g.append("</g>")
        self.add("".join(g))

    def build(self) -> str:
        defs_str = "\n  ".join(self.defs)
        body_str = "\n  ".join(self.elements)
        return (
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" '
            f'viewBox="0 0 {self.w} {self.h}" style="background:{self.bg}">\n'
            f'  <defs>\n  {defs_str}\n  </defs>\n'
            f'  <rect x="0" y="0" width="{self.w}" height="{self.h}" fill="{self.bg}"/>\n'
            f'  {body_str}\n'
            f'</svg>\n'
        )


def draw_node_box(
    svg: SvgBuilder,
    x: float,
    y: float,
    w: float,
    h: float,
    title: str,
    subtitle: str,
    meta: str,
    icon_kind: str,
    accent: str = ACC_BLUE,
    fill: str = "#FFFFFF",
) -> None:
    svg.rect(x, y, w, h, fill=fill, stroke=LINE_DARK, sw=1.3, rx=6)
    svg.rect(x, y, 4.5, h, fill=accent, stroke=accent, sw=0, rx=2)
    svg.icon(icon_kind, x + 16, y + 14, accent)
    svg.text(x + 46, y + 25, title, size=14, weight="700", color=INK)
    svg.text(x + 46, y + 43, subtitle, size=11.5, color=INK_2)
    if meta:
        svg.text(x + 16, y + h - 14, meta, size=10.5, color=MUTED, mono=True)


# =============================================================================
# 01. Infraestructura y Arquitectura General
# =============================================================================
def build_01_infraestructura_cloud() -> str:
    s = SvgBuilder(1520, 880)
    s.add_dot_grid()
    s.add_header(
        "PE-DOC-01",
        "Arquitectura e Infraestructura del Sistema",
        "Stack 100% Cloudflare Free Tier + Clientes Flutter (Android/Web) + Caja ESP32 + Brevo",
    )

    # Títulos de columna
    s.text(44, 114, "01 / CLIENTES Y HARDWARE EN CAMPO", size=11, weight="700", color=MUTED, mono=True)
    s.text(535, 114, "02 / CLOUDFLARE EDGE (CAPA GRATUITA)", size=11, weight="700", color=MUTED, mono=True)
    s.text(1140, 114, "03 / EXTERNOS Y FÍSICO", size=11, weight="700", color=MUTED, mono=True)

    # Contenedor Edge sutil
    s.rect(520, 128, 490, 668, fill=SURFACE, stroke=LINE_DARK, sw=1.2, rx=8, dashed="5,4")

    # Columna 1: Clientes & Hardware
    draw_node_box(
        s, 40, 148, 340, 140,
        "App Flutter Android (APK)",
        "Riverpod 3.5 · GoRouter 18 · Dio · AppHaptics",
        "nfc_manager (ISO14443/15693) · NFC -> WS relay",
        "phone", ACC_BLUE,
    )
    draw_node_box(
        s, 40, 348, 340, 130,
        "App Flutter Web (SPA)",
        "Cloudflare Pages · web/_redirects",
        "https://puenteestelar.pages.dev · Simulador NFC",
        "web", ACC_TEAL,
    )
    draw_node_box(
        s, 40, 540, 340, 150,
        "Caja Hardware ESP32",
        "WiFiManager AP · WebSocketsClient · 16 LEDs · 2 BTN",
        "firmware/caja-esp32/caja-esp32.ino",
        "chip", LED_GREEN,
    )
    # Sub-bloque bridge opcional
    s.rect(40, 718, 340, 68, fill=SURFACE, stroke=LINE_DARK, sw=1.1, rx=5, dashed="4,3")
    s.icon("terminal", 54, 740, INK_2)
    s.text(86, 744, "scripts/esp32-bridge.mjs (opcional local)", size=12, weight="700", color=INK)
    s.text(86, 764, "USB Serial 115200 baud <-> ws://127.0.0.1:8787", size=10.5, color=MUTED, mono=True)

    # Columna 2: Cloudflare Edge
    draw_node_box(
        s, 545, 152, 440, 185,
        "Cloudflare Workers — API Hono 4.7",
        "Zod Validator · Drizzle ORM · PBKDF2-SHA256 · JWT HS256",
        "puenteestelar-api.danielmax547.workers.dev",
        "cloud", ACC_BLUE,
    )
    s.text(561, 232, "REST: /api/health, /api/auth/*, /api/progress/*, /api/invitations", size=10.8, color=INK_2, mono=True)
    s.text(561, 254, "WS Upgrade: GET /ws/:room  ->  REALTIME_ROOM.get(id)", size=10.8, color=INK_2, mono=True)

    draw_node_box(
        s, 545, 382, 440, 165,
        "Cloudflare D1 — puenteestelar-db",
        "SQLite Serverless · 4 migraciones Drizzle (0000..0003)",
        "5 GB · 5M lecturas/día · 100k escrituras/día",
        "db", INK_2,
    )
    s.text(561, 464, "Tablas: users, email_otps, password_resets, invitations, user_progress", size=10.5, color=INK_2, mono=True)

    draw_node_box(
        s, 545, 592, 440, 180,
        "Durable Object — RealtimeRoom",
        "WebSocket Hibernation API · Sala /ws/box-default",
        "100k req/día (20 msg entrantes = 1 req, salientes gratis)",
        "bolt", ACC_TEAL,
    )
    s.text(561, 676, "Relay directo (sin SQLite): esp32_cmd y evt (READY/SLOT/BTN/NFC)", size=10.3, color=INK_2, mono=True)
    s.text(561, 698, "SQLite interno (room_messages): solo chat {type:'message'}", size=10.3, color=INK_2, mono=True)

    # Columna 3: Externos & Físico
    draw_node_box(
        s, 1135, 152, 345, 165,
        "Brevo Email API v3",
        "POST https://api.brevo.com/v3/smtp/email",
        "4 plantillas: verify, welcome, reset, invite",
        "mail", ACC_AMBER,
    )
    draw_node_box(
        s, 1135, 368, 345, 145,
        "Modo Dev Local (Fallback)",
        "ConsoleEmailProvider (imprime OTP en log)",
        "GET /api/dev/email-preview/:template",
        "terminal", INK_2,
    )
    draw_node_box(
        s, 1135, 565, 345, 145,
        "Tarjetas Físicas NFC NDEF",
        "Mazo DT (Cuidador) · Mazo ABC (Niño)",
        "Registro Text: PE:<LETRA>:<DT|ABC>",
        "nfc", ACC_AMBER,
    )

    # Conexiones ortogonales limpias sin cruzar cajas ni encimar píldoras
    s.ortho_arrow([(380, 185), (545, 185)], ACC_BLUE, label="HTTPS REST + JWT", label_pos=(462, 168))
    s.ortho_arrow([(380, 390), (455, 390), (455, 225), (545, 225)], ACC_TEAL, label="HTTPS REST", label_pos=(500, 210))
    s.ortho_arrow([(380, 250), (432, 250), (432, 622), (545, 622)], ACC_BLUE, label="WSS /ws/box-default", label_pos=(488, 606))
    s.ortho_arrow([(380, 440), (410, 440), (410, 656), (545, 656)], ACC_TEAL, label="WSS Relay", label_pos=(478, 642))
    s.ortho_arrow([(380, 688), (545, 688)], LED_GREEN, label="WSS JSON (ESP32)", label_pos=(462, 706))
    s.ortho_arrow([(380, 752), (485, 752), (485, 725), (545, 725)], INK_2, dashed="4,3")

    # Internos Edge
    s.ortho_arrow([(765, 337), (765, 382)], INK_2, label="Drizzle SQL", label_pos=(822, 360))
    s.ortho_arrow([(545, 290), (496, 290), (496, 594), (545, 594)], ACC_BLUE, label="stub.fetch()", label_pos=(496, 442))

    # Salidas hacia externos
    s.ortho_arrow([(985, 215), (1135, 215)], ACC_AMBER, label="HTTPS POST", label_pos=(1060, 198))
    s.ortho_arrow([(985, 275), (1060, 275), (1060, 435), (1135, 435)], MUTED, dashed="5,4", label="Si sin API Key", label_pos=(1060, 355))

    # Canal inferior libre: Tarjetas NFC -> App Flutter Android por borde izquierdo
    s.ortho_arrow(
        [(1307, 710), (1307, 818), (18, 818), (18, 215), (40, 215)],
        ACC_AMBER,
        dashed="5,4",
        label="Lectura NFC ISO14443 / ISO15693 (antena del teléfono Android)",
        label_pos=(730, 818),
    )

    s.add_footer("PE-DOC-01 · Fuentes: apps/api/wrangler.jsonc, apps/api/src/index.ts, apps/mobile/lib/core/config/env.dart")
    return s.build()


# =============================================================================
# 02. Topologías de Red
# =============================================================================
def build_02_topologia_red() -> str:
    s = SvgBuilder(1520, 940)
    s.add_dot_grid()
    s.add_header(
        "PE-DOC-02",
        "Diagrama de Red y Topologías de Conexión",
        "Producción TLS sobre Internet, Provisioning AP WiFiManager y Desarrollo Local Windows",
    )

    # Banda 1: Producción
    s.rect(40, 112, 1440, 224, fill=SURFACE, stroke=LINE_DARK, sw=1.2, rx=8)
    s.text(60, 140, "01 / PRODUCCIÓN — WIFI DIRECTO + CLOUDFLARE TLS (SIN PC INTERMEDIO)", size=12, weight="700", color=ACC_BLUE, mono=True)

    draw_node_box(s, 60, 160, 270, 145, "App Android / Web", "API HTTPS + Sala WSS", "Android reenvía evt:NFC", "phone", ACC_BLUE)
    draw_node_box(s, 415, 160, 250, 145, "Router WiFi / 4G", "NAT saliente TLS :443", "Sin port-forwarding", "router", INK_2)
    draw_node_box(s, 755, 160, 340, 145, "Cloudflare Edge (Anycast)", "Worker Hono + D1 + RealtimeRoom", "App HB: 8s | ESP32 HB: 15s", "cloud", ACC_TEAL)
    draw_node_box(s, 1185, 160, 275, 145, "Caja ESP32 (WIFI_STA)", "WSS /ws/box-default", "Reconexión auto 3000 ms", "chip", LED_GREEN)

    s.ortho_arrow([(330, 232), (415, 232)], ACC_BLUE, label="TLS", label_pos=(372, 212))
    s.ortho_arrow([(665, 232), (755, 232)], ACC_TEAL, arrow_start=True, label="HTTPS / WSS", label_pos=(710, 212))
    s.ortho_arrow([(1185, 232), (1095, 232)], LED_GREEN, arrow_start=True, label="WSS :443", label_pos=(1140, 212))

    # Banda 2: Provisioning
    s.rect(40, 360, 1440, 224, fill=SURFACE, stroke=LINE_DARK, sw=1.2, rx=8)
    s.text(60, 388, "02 / PROVISIONING INICIAL — PORTAL CAUTIVO WIFIMANAGER (SIN RED O TRAS RESET 8s)", size=12, weight="700", color=ACC_AMBER, mono=True)

    draw_node_box(s, 60, 408, 370, 145, "ESP32 Access Point (AP)", "SSID: PuenteEstelar-Caja | Pass: puente123", "setConfigPortalBlocking(false) · 8 azules 500ms", "chip", ACC_AMBER)
    draw_node_box(s, 555, 408, 380, 145, "Celular en Portal Captivo", "Gateway 192.168.4.1 (HTTP)", "Elige WiFi + clave + URL ws[s]://.../ws/box-default", "phone", ACC_BLUE)
    draw_node_box(s, 1055, 408, 405, 145, "Memoria NVS (Preferences)", "Namespace 'caja' · clave 'servidor'", "Reset: ambos BTN al boot o 8s en M_ESPERA", "db", LED_RED)

    s.ortho_arrow([(430, 480), (555, 480)], ACC_AMBER, arrow_start=True, label="HTTP Portal", label_pos=(492, 460))
    s.ortho_arrow([(935, 480), (1055, 480)], INK_2, label="Save Callback", label_pos=(995, 460))

    # Banda 3: Desarrollo Local (Topología en estrella limpia)
    s.rect(40, 608, 1440, 290, fill=SURFACE, stroke=LINE_DARK, sw=1.2, rx=8)
    s.text(60, 636, "03 / DESARROLLO LOCAL WINDOWS — WRANGLER DEV (:8787) SIN DOCKER", size=12, weight="700", color=ACC_TEAL, mono=True)

    # Hub central izquierda-centro
    draw_node_box(s, 60, 675, 340, 185, "PC Windows — wrangler dev", "Emula Workers + D1 local + Durable Objects", "npm run api:dev (127.0.0.1:8787)", "terminal", ACC_TEAL)
    s.text(76, 822, "LAN ESP32: npm run api:dev:lan (0.0.0.0:8787)", size=10.5, color=INK_2, mono=True)

    # 4 nodos destino alineados a la derecha en 2x2 sin cruces
    draw_node_box(s, 560, 655, 410, 100, "Flutter Web (Chrome)", "Env.apiUrl -> http://127.0.0.1:8787", "flutter run -d chrome", "web", ACC_BLUE)
    draw_node_box(s, 1050, 655, 410, 100, "Emulador Android", "Env.apiUrl -> http://10.0.2.2:8787", "flutter run -d android", "phone", ACC_BLUE)
    draw_node_box(s, 560, 778, 410, 100, "Android Físico USB", "scripts/android-dev.ps1 -> 127.0.0.1:8787", "adb reverse tcp:8787 tcp:8787", "phone", ACC_TEAL)
    draw_node_box(s, 1050, 778, 410, 100, "ESP32 USB Bridge (sin WiFi)", "scripts/esp32-bridge.mjs --port COMx", "Serial 115200 <-> ws://127.0.0.1:8787", "chip", LED_GREEN)

    # Bus vertical troncal en x=470
    s.add('<line x1="400" y1="765" x2="470" y2="765" stroke="#0F766E" stroke-width="2"/>')
    s.add('<line x1="470" y1="705" x2="470" y2="835" stroke="#0F766E" stroke-width="2"/>')
    s.add('<circle cx="470" cy="765" r="4" fill="#0F766E"/>')

    s.ortho_arrow([(470, 705), (560, 705)], ACC_BLUE, arrow_start=True, label=":8787", label_pos=(515, 688))
    s.ortho_arrow([(470, 828), (560, 828)], ACC_TEAL, arrow_start=True, label="adb reverse", label_pos=(515, 811))
    # Ramas superiores/inferiores hacia columna derecha sin cruzar tarjetas
    s.ortho_arrow([(470, 705), (470, 640), (1255, 640), (1255, 655)], ACC_BLUE, label="10.0.2.2:8787", label_pos=(860, 640))
    s.ortho_arrow([(470, 828), (470, 892), (1255, 892), (1255, 878)], LED_GREEN, arrow_start=True, label="WS Local COMx", label_pos=(860, 892))

    s.add_footer("PE-DOC-02 · Fuentes: firmware/caja-esp32/caja-esp32.ino, scripts/android-dev.ps1, scripts/esp32-bridge.mjs")
    return s.build()


# =============================================================================
# 03. Esquema Electrónico CAD / KiCad del ESP32
# =============================================================================
def build_03_esquema_electronico_esp32() -> str:
    w, h = 1680, 1080
    s = SvgBuilder(w, h, bg=KICAD_BG)

    # Marco doble estilo KiCad con cuadrícula A-D / 1-6
    m = 24
    s.add(f'<rect x="{m}" y="{m}" width="{w - 2*m}" height="{h - 2*m}" fill="none" stroke="{INK}" stroke-width="1.8"/>')
    s.add(f'<rect x="{m+18}" y="{m+18}" width="{w - 2*(m+18)}" height="{h - 2*(m+18)}" fill="none" stroke="{INK}" stroke-width="1.0"/>')

    # Ticks y coordenadas de hoja
    cols = ["1", "2", "3", "4", "5", "6"]
    cw = (w - 2 * (m + 18)) / 6.0
    for i, c in enumerate(cols):
        cx = m + 18 + (i + 0.5) * cw
        s.text(cx, m + 13, c, size=10, color=INK_2, mono=True, anchor="middle")
        s.text(cx, h - m - 5, c, size=10, color=INK_2, mono=True, anchor="middle")
        if i > 0:
            gx = m + 18 + i * cw
            s.add(f'<line x1="{gx}" y1="{m}" x2="{gx}" y2="{m+18}" stroke="{INK}" stroke-width="1"/>')
            s.add(f'<line x1="{gx}" y1="{h-m-18}" x2="{gx}" y2="{h-m}" stroke="{INK}" stroke-width="1"/>')

    rows = ["A", "B", "C", "D"]
    rh = (h - 2 * (m + 18)) / 4.0
    for i, r in enumerate(rows):
        ry = m + 18 + (i + 0.5) * rh
        s.text(m + 9, ry + 3, r, size=10, color=INK_2, mono=True, anchor="middle")
        s.text(w - m - 9, ry + 3, r, size=10, color=INK_2, mono=True, anchor="middle")
        if i > 0:
            gy = m + 18 + i * rh
            s.add(f'<line x1="{m}" y1="{gy}" x2="{m+18}" y2="{gy}" stroke="{INK}" stroke-width="1"/>')
            s.add(f'<line x1="{w-m-18}" y1="{gy}" x2="{w-m}" y2="{gy}" stroke="{INK}" stroke-width="1"/>')

    # Helpers CAD KiCad
    def wire(pts: list[tuple[float, float]]) -> None:
        pts_str = " ".join(f"{px},{py}" for px, py in pts)
        s.add(f'<polyline points="{pts_str}" fill="none" stroke="{KICAD_WIRE}" stroke-width="1.8" stroke-linejoin="round"/>')

    def junction(cx: float, cy: float) -> None:
        s.add(f'<circle cx="{cx}" cy="{cy}" r="3.2" fill="{KICAD_WIRE}"/>')

    def gnd_symbol(cx: float, cy: float) -> None:
        s.add(f'<line x1="{cx}" y1="{cy}" x2="{cx}" y2="{cy+10}" stroke="{KICAD_WIRE}" stroke-width="1.8"/>')
        s.add(f'<line x1="{cx-12}" y1="{cy+10}" x2="{cx+12}" y2="{cy+10}" stroke="{INK}" stroke-width="2.0"/>')
        s.add(f'<line x1="{cx-8}" y1="{cy+15}" x2="{cx+8}" y2="{cy+15}" stroke="{INK}" stroke-width="1.8"/>')
        s.add(f'<line x1="{cx-4}" y1="{cy+20}" x2="{cx+4}" y2="{cy+20}" stroke="{INK}" stroke-width="1.6"/>')
        s.text(cx, cy + 33, "GND", size=9.5, weight="700", color=INK_2, mono=True, anchor="middle")

    def resistor_h(x: float, y: float, ref: str, val: str = "220-330Ω") -> None:
        # Ancho 52 px
        s.add(f'<rect x="{x}" y="{y-7}" width="52" height="14" fill="{KICAD_COMP_FILL}" stroke="{KICAD_COMP_STROKE}" stroke-width="1.6"/>')
        s.text(x + 26, y - 11, ref, size=9.5, weight="700", color=KICAD_COMP_STROKE, mono=True, anchor="middle")
        s.text(x + 26, y + 18, val, size=8.8, color=INK_2, mono=True, anchor="middle")

    def led_h(cx: float, cy: float, color: str, ref: str, net: str, direction: str = "left") -> None:
        # Triángulo LED + barra cátodo + flechas emisión
        if direction == "left":
            pts = f"{cx+10},{cy-9} {cx+10},{cy+9} {cx-10},{cy}"
            bar_x = cx - 10
        else:
            pts = f"{cx-10},{cy-9} {cx-10},{cy+9} {cx+10},{cy}"
            bar_x = cx + 10
        s.add(f'<polygon points="{pts}" fill="{color}" fill-opacity="0.25" stroke="{KICAD_COMP_STROKE}" stroke-width="1.6"/>')
        s.add(f'<line x1="{bar_x}" y1="{cy-10}" x2="{bar_x}" y2="{cy+10}" stroke="{KICAD_COMP_STROKE}" stroke-width="2.0"/>')
        # Flechas luz
        s.add(f'<line x1="{cx-2}" y1="{cy-11}" x2="{cx-8}" y2="{cy-20}" stroke="{color}" stroke-width="1.4"/>')
        s.add(f'<line x1="{cx+5}" y1="{cy-11}" x2="{cx-1}" y2="{cy-20}" stroke="{color}" stroke-width="1.4"/>')
        s.text(cx, cy - 23, f"{ref} ({net})", size=9.2, weight="700", color=KICAD_LABEL, mono=True, anchor="middle")

    # Símbolo U1: ESP32 DevKit v1 al centro
    ux, uy, uw, uh = 710, 95, 260, 760
    s.add(f'<rect x="{ux}" y="{uy}" width="{uw}" height="{uh}" fill="{KICAD_COMP_FILL}" stroke="{KICAD_COMP_STROKE}" stroke-width="2.2"/>')
    s.text(ux + 10, uy - 10, "U1", size=13, weight="700", color=KICAD_COMP_STROKE, mono=True)
    s.text(ux + uw - 10, uy - 10, "ESP32-DEVKIT-V1 (3.3V)", size=12, weight="700", color=KICAD_LABEL, mono=True, anchor="end")

    # Antena & CPU internos
    s.add(f'<rect x="{ux+55}" y="{uy+20}" width="150" height="58" fill="#F3F4F6" stroke="{INK_2}" stroke-width="1.2" stroke-dasharray="4,3"/>')
    s.text(ux + uw/2, uy + 47, "ANTENA WiFi 2.4GHz", size=10, weight="700", color=INK_2, mono=True, anchor="middle")
    s.text(ux + uw/2, uy + 64, "ESP-WROOM-32", size=9.5, color=MUTED, mono=True, anchor="middle")

    # Bloque alimentación USB/3.3V en U1
    s.add(f'<rect x="{ux+55}" y="{uy+uh-78}" width="150" height="58" fill="#F3F4F6" stroke="{INK_2}" stroke-width="1.2"/>')
    s.text(ux + uw/2, uy + uh - 50, "USB 5V -> Regulador 3.3V", size=9.5, weight="700", color=INK, mono=True, anchor="middle")
    s.text(ux + uw/2, uy + uh - 33, "UART 115200 | NVS Flash", size=9, color=MUTED, mono=True, anchor="middle")

    # Bloques de agrupación esquemáticos (línea fina punteada gris KiCad)
    def net_group(x: float, y: float, gw: float, gh: float, label: str, col: str) -> None:
        s.add(f'<rect x="{x}" y="{y}" width="{gw}" height="{gh}" fill="none" stroke="{col}" stroke-width="1.1" stroke-dasharray="6,4"/>')
        s.text(x + 8, y + 16, label, size=10.5, weight="700", color=col, mono=True)

    net_group(150, 88, 500, 275, "BANCO SEL1 — 4x LED AZUL (Mazo Dactilológico / Cuidador)", LED_BLUE)
    net_group(150, 382, 500, 275, "BANCO SEL2 — 4x LED AZUL (Mazo Abecedario / Niño)", LED_CYAN)
    net_group(150, 676, 500, 178, "ENTRADAS DIGITALES — INPUT_PULLUP (Active LOW, 45ms)", INK_2)

    net_group(1030, 88, 500, 275, "BANCO OK_PINS — 4x LED VERDE (Veredicto BIEN)", LED_GREEN)
    net_group(1030, 382, 500, 275, "BANCO NO_PINS — 4x LED ROJO (Veredicto MAL / Reset)", LED_RED)

    # Cableado Izquierda: SEL1 y SEL2
    left_leds = [
        ("GPIO 25", 142, "R1", "D1", "SEL1[0]", LED_BLUE),
        ("GPIO 13", 204, "R2", "D2", "SEL1[1]", LED_BLUE),
        ("GPIO 4", 266, "R3", "D3", "SEL1[2]", LED_BLUE),
        ("GPIO 5*", 328, "R4", "D4", "SEL1[3]*", LED_BLUE),
        ("GPIO 26", 436, "R5", "D5", "SEL2[0]", LED_CYAN),
        ("GPIO 23", 498, "R6", "D6", "SEL2[1]", LED_CYAN),
        ("GPIO 2*", 560, "R7", "D7", "SEL2[2]*", LED_CYAN),
        ("GPIO 15*", 622, "R8", "D8", "SEL2[3]*", LED_CYAN),
    ]
    # Bus vertical GND izquierdo en x=112 (fuera de cajas punteadas)
    wire([(112, 142), (112, 812)])
    gnd_symbol(112, 812)

    for gpio, y, r_ref, d_ref, net, col in left_leds:
        s.text(ux + 12, y + 4, gpio, size=10.5, weight="700", color=KICAD_LABEL, mono=True)
        s.add(f'<circle cx="{ux}" cy="{y}" r="3.2" fill="{KICAD_COMP_STROKE}"/>')
        wire([(ux, y), (455, y)])
        resistor_h(403, y, r_ref)
        wire([(403, y), (300, y)])
        led_h(290, y, col, d_ref, net, direction="left")
        wire([(280, y), (112, y)])
        junction(112, y)

    # Botones izquierda (GPIO 32 y 33)
    for gpio, y, sw_ref, label, col in [
        ("GPIO 32", 734, "SW1", "BTN_OK (Verde)", LED_GREEN),
        ("GPIO 33", 804, "SW2", "BTN_NO (Rojo)", LED_RED),
    ]:
        s.text(ux + 12, y + 4, gpio, size=10.5, weight="700", color=KICAD_LABEL, mono=True)
        s.add(f'<circle cx="{ux}" cy="{y}" r="3.2" fill="{KICAD_COMP_STROKE}"/>')
        wire([(ux, y), (380, y)])
        # Símbolo pulsador NA
        s.add(f'<circle cx="380" cy="{y}" r="3.5" fill="{KICAD_COMP_FILL}" stroke="{KICAD_COMP_STROKE}" stroke-width="1.6"/>')
        s.add(f'<circle cx="315" cy="{y}" r="3.5" fill="{KICAD_COMP_FILL}" stroke="{KICAD_COMP_STROKE}" stroke-width="1.6"/>')
        s.add(f'<line x1="317" y1="{y-3}" x2="376" y2="{y-17}" stroke="{KICAD_COMP_STROKE}" stroke-width="2.0"/>')
        s.text(347, y - 22, f"{sw_ref}: {label}", size=9.5, weight="700", color=col, mono=True, anchor="middle")
        wire([(311, y), (112, y)])
        junction(112, y)

    # Cableado Derecha: OK_PINS y NO_PINS
    right_leds = [
        ("GPIO 27", 142, "R9", "D9", "OK[0]", LED_GREEN),
        ("GPIO 22", 204, "R10", "D10", "OK[1]", LED_GREEN),
        ("GPIO 21", 266, "R11", "D11", "OK[2]", LED_GREEN),
        ("GPIO 19", 328, "R12", "D12", "OK[3]", LED_GREEN),
        ("GPIO 14", 436, "R13", "D13", "NO[0]", LED_RED),
        ("GPIO 18", 498, "R14", "D14", "NO[1]", LED_RED),
        ("GPIO 17", 560, "R15", "D15", "NO[2]", LED_RED),
        ("GPIO 16", 622, "R16", "D16", "NO[3]", LED_RED),
    ]
    # Bus vertical GND derecho en x=1568 (fuera de cajas punteadas)
    wire([(1568, 142), (1568, 646)])
    gnd_symbol(1568, 646)

    for gpio, y, r_ref, d_ref, net, col in right_leds:
        s.text(ux + uw - 12, y + 4, gpio, size=10.5, weight="700", color=KICAD_LABEL, mono=True, anchor="end")
        s.add(f'<circle cx="{ux + uw}" cy="{y}" r="3.2" fill="{KICAD_COMP_STROKE}"/>')
        wire([(ux + uw, y), (1225, y)])
        resistor_h(1225, y, r_ref)
        wire([(1277, y), (1380, y)])
        led_h(1390, y, col, d_ref, net, direction="right")
        wire([(1400, y), (1568, y)])
        junction(1568, y)

    # Notas eléctricas abajo-izquierda
    s.rect(90, 876, 780, 146, fill=KICAD_COMP_FILL, stroke=INK, sw=1.1, rx=0)
    s.text(104, 898, "NOTAS ELÉCTRICAS Y LISTA DE MATERIALES (BOM)", size=11, weight="700", color=INK, mono=True)
    notes = [
        "1. Lógica GPIO: 3.3V. Con LED (Vf ≈ 2.0-3.0V) y R1..R16 = 220-330 Ω -> I_LED ≈ 2-6 mA por canal.",
        "2. Consumo pico (16 LEDs activos en E_BOOT): ~65-95 mA totales (seguro vía USB 5V -> regulador 3.3V).",
        "3. *Pines Strapping (GPIO 2, 5, 15): mantener R >= 220 Ω a GND para no alterar la secuencia de boot.",
        "4. SW1/SW2 (GPIO 32, 33): PULLUP interno en firmware (reposo HIGH; pulsado LOW); debounce 45 ms.",
        "5. Temporización 100% no bloqueante por millis() (excepto 6 destellos finales al borrar WiFi).",
    ]
    for idx, line in enumerate(notes):
        s.text(104, 920 + idx * 21, line, size=10.2, color=INK_2, mono=True)

    # Cajetín ISO estándar KiCad abajo-derecha
    tx, ty, tw, th = 1030, 876, 608, 146
    s.rect(tx, ty, tw, th, fill=KICAD_COMP_FILL, stroke=INK, sw=1.5, rx=0)
    s.add(f'<line x1="{tx}" y1="{ty+42}" x2="{tx+tw}" y2="{ty+42}" stroke="{INK}" stroke-width="1.1"/>')
    s.add(f'<line x1="{tx}" y1="{ty+86}" x2="{tx+tw}" y2="{ty+86}" stroke="{INK}" stroke-width="1.1"/>')
    s.add(f'<line x1="{tx+360}" y1="{ty+42}" x2="{tx+360}" y2="{ty+th}" stroke="{INK}" stroke-width="1.1"/>')

    s.text(tx + 14, ty + 27, "ESQUEMA ELÉCTRICO — CAJA PUENTE ESTELAR (ESP32)", size=13, weight="700", color=INK, mono=True)
    s.text(tx + 14, ty + 68, "PROYECTO: Puente Estelar (LSC / Español)", size=10.5, color=INK_2, mono=True)
    s.text(tx + 14, ty + 110, "FIRMWARE: firmware/caja-esp32/caja-esp32.ino", size=10.5, color=KICAD_LABEL, mono=True)
    s.text(tx + 14, ty + 132, "DOCUMENTO: PE-DOC-03 · ESCALA: S/E", size=10, color=MUTED, mono=True)
    s.text(tx + 374, ty + 68, "MCU: ESP32 DevKit v1", size=10.5, color=INK_2, mono=True)
    s.text(tx + 374, ty + 110, "REV: 1.0  |  HOJA: 1 / 1", size=10.5, weight="700", color=INK, mono=True)

    return s.build()


# =============================================================================
# 04. Analizador Lógico Digital de Señales LED (SIN disposición física)
# =============================================================================
def build_04_esquema_leds_y_animaciones() -> str:
    w, h = 1620, 1080
    s = SvgBuilder(w, h)
    s.add_header(
        "PE-DOC-04",
        "Cronograma Digital y Lógica de Señales LED (16 Canales)",
        "Temporización no bloqueante en millis() para Modos Estables, Efectos One-Shot y Reset WiFi (sin esquema de carcasa)",
    )

    # Tabla resumen de los 4 bancos LED (compacta, sin disposición física)
    s.text(40, 114, "MAPEO DE BANCOS LED (ALL_LEDS[16])", size=11, weight="700", color=MUTED, mono=True)
    banks = [
        ("SEL1_PINS[4]", "GPIO 25, 13, 4, 5", "Azul · Mazo Dactilológico (Cuidador)", LED_BLUE),
        ("SEL2_PINS[4]", "GPIO 26, 23, 2, 15", "Azul · Mazo Abecedario (Niño)", LED_CYAN),
        ("OK_PINS[4]", "GPIO 27, 22, 21, 19", "Verde · Invitación y Veredicto BIEN", LED_GREEN),
        ("NO_PINS[4]", "GPIO 14, 18, 17, 16", "Rojo · Veredicto MAL y Cuenta atrás WiFi", LED_RED),
    ]
    bw = 370
    for i, (name, pins, desc, col) in enumerate(banks):
        bx = 40 + i * (bw + 13)
        s.rect(bx, 124, bw, 58, fill=SURFACE, stroke=LINE_DARK, sw=1.1, rx=4)
        s.add(f'<circle cx="{bx+18}" cy="144" r="6" fill="{col}"/>')
        s.text(bx + 32, 148, f"{name}  [{pins}]", size=11, weight="700", color=INK, mono=True)
        s.text(bx + 32, 168, desc, size=10.5, color=INK_2)

    def draw_logic_wave(
        x0: float,
        y_base: float,
        wave_w: float,
        max_ms: float,
        segments: list[tuple[float, float, float]],
        color: str,
        label: str,
        detail: str,
    ) -> None:
        """Dibuja una señal digital cuadrada (LOW=0, HIGH=1) con relleno sutil."""
        s.text(40, y_base - 10, label, size=11.5, weight="700", color=INK, mono=True)
        s.text(40, y_base + 7, detail, size=10, color=MUTED)

        # Línea baseline LOW
        low_y = y_base + 8
        hi_y = y_base - 14
        s.add(f'<line x1="{x0}" y1="{low_y}" x2="{x0 + wave_w}" y2="{low_y}" stroke="{LINE}" stroke-width="1"/>')

        pts: list[tuple[float, float]] = [(x0, low_y)]
        for t0, t1, level in segments:
            px0 = x0 + (t0 / max_ms) * wave_w
            px1 = x0 + (t1 / max_ms) * wave_w
            py = hi_y if level > 0.5 else (y_base - 3 if level > 0.1 else low_y)
            if level > 0.05:
                s.add(
                    f'<rect x="{px0}" y="{py}" width="{max(1.5, px1 - px0)}" '
                    f'height="{low_y - py}" fill="{color}" fill-opacity="0.18"/>'
                )
            pts.append((px0, pts[-1][1]))
            pts.append((px0, py))
            pts.append((px1, py))
            pts.append((px1, low_y))
        pts.append((x0 + wave_w, low_y))
        pts_str = " ".join(f"{px:.1f},{py:.1f}" for px, py in pts)
        s.add(f'<polyline points="{pts_str}" fill="none" stroke="{color}" stroke-width="1.9" stroke-linejoin="miter"/>')

    # --- BLOQUE 1: MODOS ESTABLES (0 .. 1600 ms) ---
    x_wave = 410
    w_wave = 1160
    s.text(40, 206, "BLOQUE 1 — MODOS ESTABLES (pintarModo · 0..1600 ms)", size=11.5, weight="700", color=ACC_BLUE, mono=True)
    # Grilla vertical tiempo (cada 200 ms)
    for ms in range(0, 1601, 200):
        gx = x_wave + (ms / 1600.0) * w_wave
        s.add(f'<line x1="{gx}" y1="228" x2="{gx}" y2="498" stroke="#E5E7EB" stroke-width="1" stroke-dasharray="3,3"/>')
        s.text(gx, 224, f"{ms}ms", size=9.5, color=MUTED, mono=True, anchor="middle")

    modos = [
        ("M_ESPERA (WS ON)", "Ola 8 azules SEL1[0..3]->SEL2[0..3] @ 140 ms/paso", LED_BLUE,
         [(i * 140, i * 140 + 135, 1.0) for i in range(8)] + [(1120 + i * 140, min(1600, 1120 + i * 140 + 135), 1.0) for i in range(4)]),
        ("M_ESPERA (sin WS)", "Buscando: SEL1[0] 500ms | Portal AP: 8 azules 500ms", ACC_AMBER,
         [(0, 500, 1.0), (1000, 1500, 1.0)]),
        ("M_GUIA (SLOT:1)", "4 azules SEL1 HIGH continuo (turno cuidador)", LED_BLUE,
         [(0, 1600, 1.0)]),
        ("M_NINO (SLOT:2)", "4 azules SEL2 HIGH continuo (turno niño)", LED_CYAN,
         [(0, 1600, 1.0)]),
        ("M_VALIDAR (armado)", "Verde OK HIGH 0..600ms / Rojo NO HIGH 600..1200ms", LED_GREEN,
         [(0, 600, 1.0), (1200, 1600, 1.0)]),
        ("M_VALIDAR (pulsado)", "OK + NO parpadean juntos @ 120 ms (rearme 4000 ms)", LED_RED,
         [(i * 240, min(1600, i * 240 + 120), 1.0) for i in range(7)]),
    ]
    for idx, (lbl, det, col, segs) in enumerate(modos):
        draw_logic_wave(x_wave, 256 + idx * 44, w_wave, 1600.0, segs, col, lbl, det)

    # --- BLOQUE 2: EFECTOS ONE-SHOT (0 .. 2400 ms) ---
    s.add(f'<line x1="40" y1="514" x2="{w - 40}" y2="514" stroke="{LINE}" stroke-width="1.2"/>')
    s.text(40, 536, "BLOQUE 2 — EFECTOS ONE-SHOT (pintarEfecto · 0..2400 ms)", size=11.5, weight="700", color=ACC_TEAL, mono=True)
    for ms in range(0, 2401, 300):
        gx = x_wave + (ms / 2400.0) * w_wave
        s.add(f'<line x1="{gx}" y1="558" x2="{gx}" y2="915" stroke="#E5E7EB" stroke-width="1" stroke-dasharray="3,3"/>')
        s.text(gx, 554, f"{ms}ms", size=9.5, color=MUTED, mono=True, anchor="middle")

    efectos = [
        ("E_BOOT (~1680 ms)", "Barrido 16x80ms (1280ms) + parpadeo 400ms -> emite READY", ACC_BLUE,
         [(i * 80, i * 80 + 75, 0.4 + 0.035 * i) for i in range(16)] + [(1280, 1380, 1.0), (1480, 1580, 1.0)]),
        ("E_TRANSICION (600 ms)", "3 pulsos @ 100ms en SEL1 o SEL2 al entrar a GUIA/NINO", LED_CYAN,
         [(0, 100, 1.0), (200, 300, 1.0), (400, 500, 1.0)]),
        ("E_OK — BIEN (1800 ms)", "Cascada OK[0..3] (0..480ms) + parpadeo 220ms hasta 1800ms", LED_GREEN,
         [(i * 120, i * 120 + 115, 0.4 + 0.18 * i) for i in range(4)] + [(480, 700, 1.0), (920, 1140, 1.0), (1360, 1580, 1.0)]),
        ("E_ERROR — MAL (1800 ms)", "Pares cruzados NO[0,2]/NO[1,3] @ 150ms (0..1200) + fijo (1200..1800)", LED_RED,
         [(i * 150, i * 150 + 140, 1.0 if i % 2 == 0 else 0.45) for i in range(8)] + [(1200, 1800, 1.0)]),
        ("E_VICTORIA — WIN (2400 ms)", "Ruleta 12 LEDs @ 80ms (0..1920ms) + 12 LEDs HIGH (1920..2400)", LED_GREEN,
         [(i * 80, i * 80 + 74, 0.55) for i in range(24)] + [(1920, 2400, 1.0)]),
        ("E_TEST (2400 ms)", "Barrido 1 LED a la vez (16x150ms) -> emite TEST_OK", INK_2,
         [(i * 150, i * 150 + 140, 1.0) for i in range(16)]),
    ]
    for idx, (lbl, det, col, segs) in enumerate(efectos):
        draw_logic_wave(x_wave, 588 + idx * 54, w_wave, 2400.0, segs, col, lbl, det)

    # --- BLOQUE 3: BORRADO WIFI 8s ---
    s.add(f'<line x1="40" y1="930" x2="{w - 40}" y2="930" stroke="{LINE}" stroke-width="1.2"/>')
    s.text(40, 952, "BLOQUE 3 — CUENTA ATRÁS RESET WIFI (M_ESPERA · 0..9s)", size=11.5, weight="700", color=LED_RED, mono=True)
    for ms in range(0, 9001, 1000):
        gx = x_wave + (ms / 9000.0) * w_wave
        s.add(f'<line x1="{gx}" y1="972" x2="{gx}" y2="1034" stroke="#E5E7EB" stroke-width="1" stroke-dasharray="3,3"/>')
        s.text(gx, 968, f"{ms // 1000}s", size=9.5, color=MUTED, mono=True, anchor="middle")

    draw_logic_wave(
        x_wave,
        1002,
        w_wave,
        9000.0,
        [(0, 2000, 0.35), (2000, 4000, 0.55), (4000, 6000, 0.78), (6000, 8000, 1.0),
         (8000, 8150, 1.0), (8300, 8450, 1.0), (8600, 8750, 1.0)],
        LED_RED,
        "BTN_OK + BTN_NO (8 s)",
        "Enciende NO[0..3] escalonado cada 2s -> 6 destellos 150ms -> ESP.restart()",
    )

    s.add_footer("PE-DOC-04 · Fuentes: pintarModo() y pintarEfecto() en firmware/caja-esp32/caja-esp32.ino")
    return s.build()


# =============================================================================
# 05. Máquina de Estados UML y Contrato WS/Serial
# =============================================================================
def build_05_maquina_estados_esp32() -> str:
    w, h = 1560, 920
    s = SvgBuilder(w, h)
    s.add_dot_grid()
    s.add_header(
        "PE-DOC-05",
        "Statechart UML del Firmware ESP32 y Contrato de Mensajes",
        "Modos estables (enum Modo), capa de efectos superpuestos (enum Efecto) y protocolo JSON",
    )

    # Región Izquierda: Statechart UML
    s.rect(40, 108, 955, 510, fill="#FFFFFF", stroke=LINE_DARK, sw=1.2, rx=8)
    s.text(58, 132, "AUTÓMATA PRINCIPAL (enum Modo · slotDeModo)", size=11, weight="700", color=MUTED, mono=True)

    # Pseudo-estado inicial
    s.add(f'<circle cx="110" cy="215" r="10" fill="{INK}"/>')
    s.ortho_arrow([(120, 215), (175, 215)], INK, label="setup()", label_pos=(148, 195))

    def uml_state(x: float, y: float, sw_w: float, sw_h: float, name: str, entry: str, do_txt: str, col: str) -> None:
        s.rect(x, y, sw_w, sw_h, fill="#FFFFFF", stroke=col, sw=1.8, rx=12)
        s.add(f'<line x1="{x}" y1="{y+34}" x2="{x+sw_w}" y2="{y+34}" stroke="{col}" stroke-width="1.2"/>')
        s.text(x + sw_w / 2, y + 22, name, size=13, weight="700", color=col, mono=True, anchor="middle")
        s.text(x + 14, y + 56, f"entry / {entry}", size=10.5, color=INK, mono=True)
        s.text(x + 14, y + 78, f"do    / {do_txt}", size=10.5, color=INK_2, mono=True)

    uml_state(175, 165, 310, 104, "M_ESPERA  [slot=0]", "emit SLOT(0), reset botones", "Ola azules 140ms / AP 500ms", INK_2)
    uml_state(615, 165, 345, 104, "M_GUIA  [slot=1]", "E_TRANSICION (600ms)", "SEL1[0..3] ON (Mazo DT)", LED_BLUE)
    uml_state(615, 445, 345, 104, "M_NINO  [slot=2]", "E_TRANSICION (600ms)", "SEL2[0..3] ON (Mazo ABC)", LED_CYAN)
    uml_state(175, 420, 340, 165, "M_VALIDAR  [slot=0]", "botonesArmados = true", "OK/NO alternan 600ms", LED_GREEN)

    # Sub-estados dentro de M_VALIDAR
    s.rect(192, 512, 145, 58, fill=SURFACE, stroke=LED_GREEN, sw=1.1, rx=6)
    s.text(264, 534, "Armado", size=11, weight="700", color=LED_GREEN, mono=True, anchor="middle")
    s.text(264, 553, "Lee BTN_OK/NO", size=9.5, color=INK_2, anchor="middle")

    s.rect(358, 512, 142, 58, fill=SURFACE, stroke=LED_RED, sw=1.1, rx=6)
    s.text(429, 534, "Desarmado", size=11, weight="700", color=LED_RED, mono=True, anchor="middle")
    s.text(429, 553, "Rearme 4000ms", size=9.5, color=INK_2, anchor="middle")
    s.ortho_arrow([(337, 541), (358, 541)], INK, sw=1.3)

    # Transiciones principales
    s.ortho_arrow([(485, 215), (615, 215)], LED_BLUE, label="1 | SLOT:1", label_pos=(550, 196))
    s.ortho_arrow([(787, 269), (787, 445)], LED_CYAN, label="2 | SLOT:2", label_pos=(848, 357))
    s.ortho_arrow([(615, 495), (515, 495)], LED_GREEN, label="VALIDAR", label_pos=(565, 475))
    s.ortho_arrow([(260, 420), (260, 269)], INK_2, label="0 | ESPERA", label_pos=(205, 345))
    s.ortho_arrow([(395, 269), (395, 420)], LED_GREEN, label="VALIDAR", label_pos=(450, 345))

    # Región Ortogonal Derecha: Efectos & Botones
    s.rect(1015, 108, 505, 245, fill=SURFACE, stroke=LINE_DARK, sw=1.2, rx=8)
    s.text(1033, 132, "REGIÓN ORTOGONAL — enum Efecto (no bloqueante)", size=11, weight="700", color=ACC_AMBER, mono=True)
    ef_lines = [
        ("BIEN / OK", "veredicto(true) -> E_OK (1800 ms)"),
        ("MAL / NO / ERR", "veredicto(false) -> E_ERROR (1800 ms)"),
        ("WIN / VICTORIA", "iniciarEfecto(E_VICTORIA) (2400 ms)"),
        ("TEST", "iniciarEfecto(E_TEST) -> emite TEST_OK"),
    ]
    for i, (cmd, act) in enumerate(ef_lines):
        ry = 162 + i * 32
        s.rect(1033, ry - 15, 135, 23, fill="#FFFFFF", stroke=ACC_AMBER, sw=1.0, rx=4)
        s.text(1100, ry, cmd, size=10.5, weight="700", color=ACC_AMBER, mono=True, anchor="middle")
        s.text(1180, ry, act, size=11, color=INK)
    s.text(1033, 304, "Regla: Si cambia Modo durante un efecto, éste NO se corta;", size=10.8, weight="700", color=INK_2)
    s.text(1033, 324, "al terminar, actualizarLuces() pinta el nuevo Modo vigente.", size=10.8, color=INK_2)

    s.rect(1015, 372, 505, 246, fill=SURFACE, stroke=LINE_DARK, sw=1.2, rx=8)
    s.text(1033, 396, "FILTRO DE BOTONES FÍSICOS (debounce 45 ms)", size=11, weight="700", color=LED_GREEN, mono=True)
    btn_rules = [
        "1. En M_ESPERA, M_GUIA, M_NINO: # boton ignorado en modo ...",
        "2. En M_VALIDAR con botonesArmados == true:",
        "   - botonesArmados = false; pulsadoEn = millis();",
        "   - emite {\"evt\":\"BTN\",\"res\":\"BIEN|MAL\",\"slot\":0}",
        "3. Si la app no responde en REARME_MS (4000 ms):",
        "   - se rearma automáticamente para no bloquear la caja.",
        "4. Reset WiFi: ambos BTN == LOW por 8000 ms (solo M_ESPERA).",
    ]
    for i, ln in enumerate(btn_rules):
        s.text(1033, 428 + i * 26, ln, size=10.8, color=INK if i in (1, 6) else INK_2, mono=(i in (2, 3)))

    # Tabla Inferior: Contrato JSON
    s.rect(40, 640, 1480, 244, fill="#FFFFFF", stroke=LINE_DARK, sw=1.2, rx=8)
    s.text(58, 666, "CONTRATO DE MENSAJES — WebSocket (/ws/box-default) y Serial (115200 baud)", size=11.5, weight="700", color=INK, mono=True)
    s.add(f'<line x1="40" y1="680" x2="1520" y2="680" stroke="{LINE}" stroke-width="1"/>')
    s.add(f'<line x1="780" y1="680" x2="780" y2="884" stroke="{LINE}" stroke-width="1"/>')

    s.text(58, 706, "COMANDOS ENTRANTES (App -> DO -> ESP32)", size=11, weight="700", color=ACC_BLUE, mono=True)
    in_rows = [
        ("WS Envelope", '{"type":"esp32_cmd","cmd":"<COMANDO>"}'),
        ("Modo Espera / Guía / Niño", "0 | ESPERA  /  1 | SLOT:1 | MODO:GUIA  /  2 | SLOT:2 | MODO:NINO"),
        ("Modo Validación", "VALIDAR | MODO:VALIDAR"),
        ("Veredictos / Efectos", "BIEN | OK  /  MAL | NO | ERR  /  WIN | VICTORIA  /  TEST"),
        ("Keepalive / Sync", "PING   (la app envía PING cada 8 s en sesiones activas)"),
    ]
    for i, (k, v) in enumerate(in_rows):
        s.text(58, 738 + i * 30, k, size=10.5, weight="700", color=INK)
        s.text(260, 738 + i * 30, v, size=10.3, color=INK_2, mono=True)

    s.text(800, 706, "EVENTOS SALIENTES (ESP32 -> Serial + WS Room)", size=11, weight="700", color=ACC_TEAL, mono=True)
    out_rows = [
        ("Boot / WS Connected", '{"evt":"READY","slots":2}  (la app reenvía su _mode actual)'),
        ("Cambio de Modo", '{"evt":"SLOT","val":1,"modo":"GUIA"}'),
        ("Pulsación Válida", '{"evt":"BTN","res":"BIEN","slot":0}  |  "res":"MAL"'),
        ("Respuesta PING", '{"evt":"PONG","slot":0,"modo":"VALIDAR"}'),
        ("Fin TEST / Logs", '{"evt":"TEST_OK"}  |  Líneas "#" solo en Serial (ignoradas en WS)'),
    ]
    for i, (k, v) in enumerate(out_rows):
        s.text(800, 738 + i * 30, k, size=10.5, weight="700", color=INK)
        s.text(975, 738 + i * 30, v, size=10.3, color=INK_2, mono=True)

    s.add_footer("PE-DOC-05 · Fuentes: firmware/caja-esp32/caja-esp32.ino, apps/mobile/lib/features/teaching/data/box_hardware_service.dart")
    return s.build()


# =============================================================================
# 06. Diagrama de Secuencia UML: Modo Enseñanza y Modo Repaso
# =============================================================================
def build_06_flujo_sesion_ensenanza() -> str:
    w, h = 1580, 1060
    s = SvgBuilder(w, h)
    s.add_header(
        "PE-DOC-06",
        "Diagrama de Secuencia: Modo Enseñanza y Modo Repaso",
        "Sincronización cronológica entre Cuidador/Niño, App Flutter (NFC + Háptica), Caja ESP32 y API Cloudflare",
    )

    # 4 Lifelines
    lanes = [
        (190, "Cuidador / Niño", "Interacción física + tarjetas", ACC_BLUE),
        (580, "App Flutter", "TeachingSession + NFC + Haptics", ACC_TEAL),
        (1010, "Caja ESP32", "WSS /ws/box-default (16 LEDs)", LED_GREEN),
        (1390, "API Workers + D1", "Progreso, insignias y avatares", INK_2),
    ]
    y_top, y_bot = 115, 838
    for lx, name, sub, col in lanes:
        s.rect(lx - 115, y_top, 230, 52, fill=SURFACE, stroke=col, sw=1.5, rx=6)
        s.text(lx, y_top + 22, name, size=13, weight="700", color=col, anchor="middle")
        s.text(lx, y_top + 40, sub, size=10, color=MUTED, anchor="middle")
        s.add(f'<line x1="{lx}" y1="{y_top+52}" x2="{lx}" y2="{y_bot}" stroke="{LINE_DARK}" stroke-width="1.3" stroke-dasharray="5,4"/>')

    # Barras de activación sutiles en App
    s.rect(573, 185, 14, 635, fill="#CCFBF1", stroke=ACC_TEAL, sw=1, rx=2)
    s.rect(1003, 210, 14, 550, fill="#DCFCE7", stroke=LED_GREEN, sw=1, rx=2)

    # Bandas de fase
    def phase_band(y: float, txt: str, col: str) -> None:
        s.rect(50, y, 1480, 24, fill=SURFACE, stroke=col, sw=1, rx=3)
        s.text(64, y + 16, txt, size=10.5, weight="700", color=col, mono=True)

    def seq_msg(y: float, x1: float, x2: float, num: int, txt: str, col: str, dashed: bool = False) -> None:
        mid = s.ensure_arrow_marker(col)
        dash_attr = ' stroke-dasharray="5,4"' if dashed else ""
        s.add(f'<line x1="{x1}" y1="{y}" x2="{x2}" y2="{y}" stroke="{col}" stroke-width="1.6"{dash_attr} marker-end="url(#{mid})"/>')
        tx = (x1 + x2) / 2.0
        w_est = len(txt) * 6.5 + 34
        s.add(f'<rect x="{tx - w_est/2}" y="{y - 19}" width="{w_est}" height="16" rx="3" fill="#FFFFFF"/>')
        s.text(tx, y - 7, f"{num}. {txt}", size=10.5, weight="700", color=col, mono=True, anchor="middle")

    phase_band(182, "FASE 1 · TURNO CUIDADOR (caregiverIntro -> caregiverSignApproved · LEDs SEL1)", ACC_BLUE)
    seq_msg(232, 587, 1003, 1, 'esp32_cmd: "SLOT:1"  (M_GUIA -> SEL1 azules)', ACC_BLUE)
    seq_msg(272, 190, 573, 2, "Escanea tarjetas NFC mazo DT (PE:<L>:DT)", ACC_AMBER)
    seq_msg(312, 587, 1003, 3, 'Eval: "BIEN" (E_OK)  |  "MAL" (E_ERROR + rosado 5s)', LED_GREEN)
    seq_msg(352, 587, 587, 4, "", ACC_TEAL)  # placeholder visual video
    s.rect(425, 330, 310, 26, fill="#FFFFFF", stroke=ACC_TEAL, sw=1, rx=4)
    s.text(580, 347, "4. caregiverSignWatch: Video LSC (lento/replay)", size=10.5, weight="700", color=ACC_TEAL, mono=True, anchor="middle")
    seq_msg(388, 587, 1003, 5, 'esp32_cmd: "VALIDAR" + AppHaptics pulso cada 1.8s', LED_GREEN)
    seq_msg(426, 190, 1003, 6, "Cuidador pulsa BTN_OK (Verde) o BTN_NO (Rojo)", INK_2)
    seq_msg(464, 1003, 587, 7, '{"evt":"BTN","res":"BIEN|MAL"} -> envía BIEN o MAL', LED_GREEN, dashed=True)

    phase_band(492, "FASE 2 · TURNO NIÑO (childTurnHandoff -> childWhiteboardApproved · LEDs SEL2)", ACC_TEAL)
    seq_msg(540, 587, 1003, 8, 'childTurnHandoff: "0" -> childSpell: "SLOT:2" (SEL2)', ACC_TEAL)
    seq_msg(580, 190, 573, 9, "Niño escanea NFC mazo ABC (PE:<L>:ABC · Á≠A, Ñ≠N)", ACC_AMBER)
    seq_msg(620, 587, 1003, 10, 'Eval: "BIEN" / "MAL"  ->  childWhiteboard ("0")', ACC_TEAL)
    seq_msg(660, 587, 1003, 11, 'childWhiteboardValidating: "VALIDAR" + AppHaptics 1.8s', LED_GREEN)
    seq_msg(698, 1003, 587, 12, '{"evt":"BTN","res":"BIEN"} (si MAL -> vuelve a tablero)', LED_GREEN, dashed=True)

    phase_band(726, "FASE 3 · CIERRE DEL NIVEL (tras aprobar palabra 5 de 5)", LED_GREEN)
    seq_msg(774, 587, 1003, 13, 'esp32_cmd: "WIN" (Ruleta victoria 12 LEDs, 2400 ms)', LED_GREEN)
    seq_msg(814, 587, 1390, 14, "POST /api/progress/level-complete (JWT) -> 200 {badges, rewards}", INK_2)

    # Banda comparativa inferior: Modo Repaso
    s.rect(40, 862, 1500, 152, fill=SURFACE, stroke=LINE_DARK, sw=1.2, rx=8)
    s.text(60, 888, "VARIANTE: MODO REPASO (ReviewSessionNotifier · 10 ReviewStep)", size=12, weight="700", color=ACC_BLUE, mono=True)
    rep_cols = [
        ("Desbloqueo y Preparación", "Requiere >= 1 nivel completado. Baraja las 5 palabras del nivel e ignora tarjetas NFC."),
        ("Ciclo sin Deletreo", "Cuidador ve imagen -> hace seña -> VALIDAR (lscCorrect). Niño ve seña -> escribe -> VALIDAR (spanishCorrect)."),
        ("Hardware y Guardado", "Usa solo hardwareMode '0' y 'VALIDAR' + 'WIN' al final. Persiste en POST /api/progress/review-session."),
    ]
    for i, (rt, rd) in enumerate(rep_cols):
        rx = 60 + i * 490
        s.rect(rx, 904, 465, 92, fill="#FFFFFF", stroke=LINE, sw=1.1, rx=5)
        s.text(rx + 14, 928, rt, size=12, weight="700", color=INK)
        # Wrap en 2 líneas limpias
        mid_i = len(rd) // 2
        sp = rd.find(" ", mid_i - 6)
        l1, l2 = (rd[:sp], rd[sp+1:]) if sp > 0 else (rd, "")
        s.text(rx + 14, 952, l1, size=10.8, color=INK_2)
        if l2:
            s.text(rx + 14, 972, l2, size=10.8, color=INK_2)

    s.add_footer("PE-DOC-06 · Fuentes: teaching_session_provider.dart, review_session_provider.dart")
    return s.build()


# =============================================================================
# 07. Esquema ER Crow's Foot + Mapa de Endpoints API
# =============================================================================
def build_07_modelo_datos_y_api() -> str:
    w, h = 1660, 1000
    s = SvgBuilder(w, h)
    s.add_dot_grid()
    s.add_header(
        "PE-DOC-07",
        "Modelo Relacional (Cloudflare D1 + DO SQLite) y Mapa de API",
        "Esquema Drizzle ORM (4 migraciones), relaciones Crow's Foot, endpoints Hono y controles criptográficos",
    )

    s.text(40, 114, "01 / ESQUEMA DE DATOS (CLOUDFLARE D1 + REALTIMEROOM)", size=11, weight="700", color=MUTED, mono=True)
    s.text(950, 114, "02 / ENDPOINTS HTTP / WS Y SEGURIDAD", size=11, weight="700", color=MUTED, mono=True)

    def er_table(x: float, y: float, tw: float, title: str, cols: list[tuple[str, str, str]], accent: str = ACC_BLUE) -> float:
        row_h = 22
        th = 32 + len(cols) * row_h + 8
        s.rect(x, y, tw, th, fill="#FFFFFF", stroke=LINE_DARK, sw=1.4, rx=5)
        s.rect(x, y, tw, 30, fill=SURFACE, stroke=LINE_DARK, sw=1.2, rx=4)
        s.rect(x, y, 5, 30, fill=accent, stroke=accent, sw=0, rx=2)
        s.text(x + 14, y + 20, title, size=12, weight="700", color=INK, mono=True)
        for i, (key, cname, ctype) in enumerate(cols):
            cy = y + 48 + i * row_h
            if key:
                kcol = ACC_AMBER if key == "PK" else (ACC_BLUE if "FK" in key else ACC_TEAL)
                s.rect(x + 10, cy - 12, 34, 16, fill=SURFACE, stroke=kcol, sw=0.9, rx=3)
                s.text(x + 27, cy, key, size=9, weight="700", color=kcol, mono=True, anchor="middle")
            s.text(x + 52, cy, cname, size=10.8, color=INK, mono=True)
            s.text(x + tw - 12, cy, ctype, size=10, color=MUTED, mono=True, anchor="end")
        return th

    # Tablas D1
    er_table(40, 132, 360, "users", [
        ("PK", "id", "TEXT (UUID)"),
        ("UK", "email", "TEXT NOT NULL"),
        ("", "display_name / phone", "TEXT"),
        ("", "password_hash", "PBKDF2-SHA256"),
        ("", "email_verified / _at", "INT / TS"),
        ("", "onboarding_completed", "INT (bool)"),
        ("", "caregiver_name / _config", "TEXT / JSON"),
        ("", "child_name / _config", "TEXT / JSON"),
        ("", "created_at / updated_at", "TIMESTAMP"),
    ], ACC_BLUE)

    er_table(480, 132, 415, "email_otps  [idx_email_otps_lookup]", [
        ("PK", "id", "TEXT"),
        ("FK", "user_id -> users.id", "CASCADE"),
        ("", "email / purpose", "verify | reset"),
        ("", "code_hash", "SHA-256"),
        ("", "attempts / expires_at / consumed_at", "INT / TS"),
    ], ACC_AMBER)

    er_table(480, 326, 415, "password_resets", [
        ("PK", "id", "TEXT"),
        ("FK", "user_id -> users.id", "CASCADE"),
        ("", "token_hash", "SHA-256"),
        ("", "expires_at / used_at / created_at", "TIMESTAMP"),
    ], LED_RED)

    er_table(480, 492, 415, "invitations  [idx_invitations_inviter_date]", [
        ("PK", "id", "TEXT"),
        ("FK", "inviter_user_id -> users.id", "CASCADE"),
        ("", "recipient_email / recipient_name", "TEXT"),
        ("", "personal_message / sent_at", "TEXT / TS"),
    ], ACC_TEAL)

    er_table(40, 430, 360, "user_progress", [
        ("PK/FK", "user_id -> users.id", "CASCADE"),
        ("", "completed_levels_json", "JSON"),
        ("", "activity_dates_json", "JSON (UTC)"),
        ("", "review_lsc / spanish_correct", "INT"),
        ("", "consecutive / max_no_hints", "INT"),
        ("", "max_word_corrections_in_level", "INT"),
        ("", "unlocked_badges_json / updated_at", "JSON / TS"),
    ], LED_GREEN)

    er_table(40, 695, 855, "RealtimeRoom SQLite: room_messages  (aislado por :room)", [
        ("PK", "id", "INTEGER AUTOINCREMENT"),
        ("", "sender / content / created_at", "TEXT (solo chat; esp32_cmd y evt son relay sin SQLite)"),
    ], ACC_TEAL)

    # Conectores Crow's Foot ortogonales
    def crows_foot(x1: float, y1: float, x2: float, y2: float, many: bool = True, col: str = INK_2) -> None:
        mid_x = (x1 + x2) / 2.0
        s.add(f'<polyline points="{x1},{y1} {mid_x},{y1} {mid_x},{y2} {x2},{y2}" fill="none" stroke="{col}" stroke-width="1.5"/>')
        # Barra "1" en x1
        s.add(f'<line x1="{x1+8}" y1="{y1-7}" x2="{x1+8}" y2="{y1+7}" stroke="{col}" stroke-width="1.5"/>')
        if many:
            # Pata de gallo en x2
            s.add(f'<line x1="{x2-10}" y1="{y2}" x2="{x2}" y2="{y2-7}" stroke="{col}" stroke-width="1.5"/>')
            s.add(f'<line x1="{x2-10}" y1="{y2}" x2="{x2}" y2="{y2+7}" stroke="{col}" stroke-width="1.5"/>')
            s.add(f'<circle cx="{x2-13}" cy="{y2}" r="3.5" fill="#FFFFFF" stroke="{col}" stroke-width="1.3"/>')
        else:
            s.add(f'<line x1="{x2-8}" y1="{y2-7}" x2="{x2-8}" y2="{y2+7}" stroke="{col}" stroke-width="1.5"/>')

    crows_foot(400, 175, 480, 185, many=True, col=ACC_AMBER)
    crows_foot(400, 235, 480, 380, many=True, col=LED_RED)
    crows_foot(400, 285, 480, 545, many=True, col=ACC_TEAL)
    # 1:1 vertical users -> user_progress
    s.add(f'<line x1="220" y1="370" x2="220" y2="430" stroke="{LED_GREEN}" stroke-width="1.6"/>')
    s.add(f'<line x1="213" y1="380" x2="227" y2="380" stroke="{LED_GREEN}" stroke-width="1.5"/>')
    s.add(f'<line x1="213" y1="420" x2="227" y2="420" stroke="{LED_GREEN}" stroke-width="1.5"/>')
    s.text(234, 404, "1:1", size=10, weight="700", color=LED_GREEN, mono=True)

    # Panel Derecho: Tabla de Endpoints HTTP/WS
    s.rect(945, 132, 675, 576, fill="#FFFFFF", stroke=LINE_DARK, sw=1.3, rx=6)
    endpoints = [
        ("GET", "/api/health", "Public", "SELECT 1 en D1 (200/503)"),
        ("POST", "/api/auth/register", "Public", "Crea user + user_progress + OTP verify"),
        ("POST", "/api/auth/verify-email", "Public", "Valida OTP 6d + welcome email + JWT"),
        ("POST", "/api/auth/resend-verification", "Public", "Reenvía OTP (cooldown 60s, max 10/d)"),
        ("POST", "/api/auth/login", "Public", "Verifica PBKDF2 + emailVerified -> JWT"),
        ("GET", "/api/auth/me", "JWT", "Perfil + configs avatar cuidador/niño"),
        ("PATCH", "/api/auth/profile", "JWT", "Actualiza perfil, clave y avatares"),
        ("POST", "/api/auth/forgot-password", "Public", "Emite OTP password_reset (TTL 15m)"),
        ("POST", "/api/auth/verify-reset-otp", "Public", "Emite resetToken SHA-256 (TTL 10m)"),
        ("POST", "/api/auth/reset-password", "Public", "Actualiza clave y consume resetToken"),
        ("GET", "/api/progress", "JWT", "Planetas, racha UTC, stats y 9 insignias"),
        ("POST", "/api/progress/level-complete", "JWT", "Valida orden, evalúa insignias/avatares"),
        ("POST", "/api/progress/review-session", "JWT", "Registra aciertos LSC/Español (nivel>=1)"),
        ("POST", "/api/invitations", "JWT", "Correo Brevo (5/24h, 1h/destinatario)"),
        ("GET", "/api/dev/email-preview/:tpl", "Local", "Preview HTML verify/reset/welcome/invite"),
        ("GET", "/ws/:room", "WS", "Upgrade 101 -> RealtimeRoom Durable Object"),
    ]
    mcols = {"GET": ACC_TEAL, "POST": ACC_BLUE, "PATCH": ACC_AMBER, "WS": LED_GREEN}
    for i, (meth, path, auth, desc) in enumerate(endpoints):
        ry = 158 + i * 33
        if i > 0:
            s.add(f'<line x1="955" y1="{ry-19}" x2="1610" y2="{ry-19}" stroke="#F1F5F9" stroke-width="1"/>')
        mc = mcols[meth]
        s.rect(958, ry - 12, 48, 18, fill=SURFACE, stroke=mc, sw=1.0, rx=3)
        s.text(982, ry + 1, meth, size=9.5, weight="700", color=mc, mono=True, anchor="middle")
        s.text(1016, ry + 1, path, size=10.5, weight="700", color=INK, mono=True)
        acol = ACC_BLUE if auth == "JWT" else (LED_GREEN if auth == "WS" else MUTED)
        s.text(1300, ry + 1, f"[{auth}]", size=9.5, weight="700", color=acol, mono=True)
        s.text(1355, ry + 1, desc, size=10, color=INK_2)

    # Panel Seguridad abajo-derecha
    s.rect(945, 725, 675, 130, fill=SURFACE, stroke=INK, sw=1.2, rx=6)
    s.text(963, 750, "CONTROLES CRIPTOGRÁFICOS Y RATE LIMIT", size=11, weight="700", color=INK, mono=True)
    sec_lines = [
        "• Passwords: PBKDF2-SHA256 (100,000 iter, salt 16B, 256b) + constantTimeEqual().",
        "• Sesión: JWT HS256 (exp 7 días) vía middleware requireAuth -> c.set('userId').",
        "• OTP: 6 dígitos sin sesgo (rejection sampling), SHA-256(purpose:email:code:secret).",
        "• Límites OTP: TTL 10m (verify) / 15m (reset) · cooldown 60s · max 5 intentos · 10/24h.",
    ]
    for i, sl in enumerate(sec_lines):
        s.text(963, 774 + i * 20, sl, size=10.3, color=INK_2, mono=True)

    s.add_footer("PE-DOC-07 · Fuentes: apps/api/src/db/schema.ts, auth.ts, progress.ts, invitations.ts, crypto.ts, otp.ts")
    return s.build()


# =============================================================================
# 08. Arquitectura App Flutter, Rutas GoRouter y Gamificación
# =============================================================================
def build_08_arquitectura_app_flutter() -> str:
    w, h = 1580, 960
    s = SvgBuilder(w, h)
    s.add_dot_grid()
    s.add_header(
        "PE-DOC-08",
        "Arquitectura Flutter, Árbol de Rutas GoRouter y Gamificación",
        "Capas Riverpod 3.5, flujo de guards de sesión, 3 planetas (75 palabras), 9 insignias y recompensas",
    )

    # Bloque Superior Izquierdo: Capas Flutter
    s.rect(40, 110, 670, 388, fill=SURFACE, stroke=LINE_DARK, sw=1.2, rx=8)
    s.text(58, 136, "01 / ARQUITECTURA POR CAPAS (apps/mobile/lib/)", size=11, weight="700", color=MUTED, mono=True)

    layers = [
        ("CAPA UI & FEATURES (9 módulos)", "auth · onboarding · home · teaching · review · progress · badges · characters · profile", ACC_BLUE),
        ("CAPA ESTADO (Riverpod 3.5)", "authProvider · progressProvider · teachingSessionProvider · reviewSessionProvider · boxHardwareProvider", ACC_TEAL),
        ("SERVICIOS HARDWARE Y RED", "BoxHardwareNotifier (WSS) · PhoneNfcReader (ISO14443/15693) · AppHaptics (Android/iOS/Web) · Dio", LED_GREEN),
        ("CORE TRANSVERSAL", "config/env.dart · router/app_router.dart · storage/ (SharedPreferences) · theme/ · widgets/", INK_2),
    ]
    for i, (lt, ld, lc) in enumerate(layers):
        ly = 154 + i * 82
        s.rect(58, ly, 634, 66, fill="#FFFFFF", stroke=lc, sw=1.4, rx=6)
        s.text(74, ly + 25, lt, size=12, weight="700", color=lc, mono=True)
        s.text(74, ly + 47, ld, size=10.5, color=INK_2)
        if i < 3:
            s.ortho_arrow([(375, ly + 66), (375, ly + 82)], INK_2, sw=1.4)

    # Bloque Superior Derecho: Árbol de Decisión GoRouter
    s.rect(735, 110, 805, 388, fill=SURFACE, stroke=LINE_DARK, sw=1.2, rx=8)
    s.text(755, 136, "02 / ÁRBOL DE DECISIÓN Y GUARDS (GoRouter 18 · _AuthRouterRefresh)", size=11, weight="700", color=MUTED, mono=True)

    def diamond(cx: float, cy: float, rw: float, rh: float, txt: str, col: str) -> None:
        pts = f"{cx},{cy-rh} {cx+rw},{cy} {cx},{cy+rh} {cx-rw},{cy}"
        s.add(f'<polygon points="{pts}" fill="#FFFFFF" stroke="{col}" stroke-width="1.6"/>')
        s.text(cx, cy + 4, txt, size=11, weight="700", color=col, mono=True, anchor="middle")

    diamond(855, 225, 92, 40, "¿isAuthenticated?", ACC_AMBER)
    s.rect(755, 330, 200, 120, fill="#FFFFFF", stroke=ACC_AMBER, sw=1.3, rx=6)
    s.text(770, 355, "Rutas Públicas", size=12, weight="700", color=ACC_AMBER)
    for i, r in enumerate(["/ (Welcome)", "/auth?tab=login|signup", "/verify-email", "/forgot-password"]):
        s.text(770, 378 + i * 18, r, size=10.3, color=INK_2, mono=True)
    s.ortho_arrow([(855, 265), (855, 330)], ACC_AMBER, label="NO", label_pos=(830, 296))

    diamond(1110, 225, 95, 40, "¿onboardingOK?", ACC_BLUE)
    s.ortho_arrow([(947, 225), (1015, 225)], ACC_BLUE, label="SÍ", label_pos=(981, 207))

    s.rect(1010, 330, 205, 120, fill="#FFFFFF", stroke=ACC_BLUE, sw=1.3, rx=6)
    s.text(1025, 355, "Onboarding Obligatorio", size=12, weight="700", color=ACC_BLUE)
    for i, r in enumerate(["/onboarding/tutorial", "/onboarding/caregiver", "/onboarding/child", "Guarda en PATCH /profile"]):
        s.text(1025, 378 + i * 18, r, size=10.3, color=INK_2, mono=True)
    s.ortho_arrow([(1110, 265), (1110, 330)], ACC_BLUE, label="NO", label_pos=(1085, 296))

    s.rect(1280, 155, 240, 145, fill="#FFFFFF", stroke=ACC_TEAL, sw=1.4, rx=6)
    s.text(1295, 180, "Shell 4 Tabs (NavBar)", size=12, weight="700", color=ACC_TEAL)
    for i, r in enumerate(["/home (Planetas)", "/badges (9 Insignias)", "/customize (Avatares)", "/profile + /profile/edit"]):
        s.text(1295, 205 + i * 21, r, size=10.5, color=INK_2, mono=True)
    s.ortho_arrow([(1205, 225), (1280, 225)], ACC_TEAL, label="SÍ", label_pos=(1242, 207))

    s.rect(1280, 330, 240, 145, fill="#FFFFFF", stroke=LED_GREEN, sw=1.4, rx=6)
    s.text(1295, 355, "Fullscreen (_rootNav)", size=12, weight="700", color=LED_GREEN)
    for i, r in enumerate(["/home/planet/:id", "/teach/:planet/:lvl", "/review/:planet/:lvl", "/tutorial-help?mode="]):
        s.text(1295, 380 + i * 21, r, size=10.5, color=INK_2, mono=True)
    s.ortho_arrow([(1400, 300), (1400, 330)], LED_GREEN)

    # Bloque Inferior: Progresión + Insignias + Recompensas
    s.rect(40, 520, 1500, 392, fill=SURFACE, stroke=LINE_DARK, sw=1.2, rx=8)
    s.text(58, 546, "03 / PROGRESIÓN PEDAGÓGICA (WordCatalog) Y GAMIFICACIÓN (progress.ts)", size=11, weight="700", color=MUTED, mono=True)

    planets = [
        ("1. familia — Planeta Hogar", "Abierto desde el inicio", "5 niveles x 5 = 25 señas (Mamá..Suegro)", ACC_BLUE),
        ("2. tiempo — Planeta Tiempo", "Requiere 5/5 en Hogar", "5 niveles x 5 = 25 señas (Hoy..Puntualidad)", ACC_TEAL),
        ("3. emocion — Planeta Emoción", "Requiere 5/5 en Tiempo", "5 niveles x 5 = 25 señas (Bien..Gratitud)", LED_GREEN),
    ]
    for i, (pn, pr, pw, pc) in enumerate(planets):
        px = 58 + i * 505
        s.rect(px, 562, 445, 96, fill="#FFFFFF", stroke=pc, sw=1.5, rx=6)
        s.text(px + 16, 588, pn, size=13, weight="700", color=pc)
        s.text(px + 16, 612, pr, size=11, weight="700", color=INK)
        s.text(px + 16, 636, pw, size=10.8, color=INK_2, mono=True)
        if i < 2:
            s.ortho_arrow([(px + 445, 610), (px + 505, 610)], pc, label="5/5", label_pos=(px + 475, 592))

    # Matriz 9 insignias
    s.rect(58, 678, 920, 214, fill="#FFFFFF", stroke=LINE_DARK, sw=1.2, rx=6)
    s.text(74, 704, "9 INSIGNIAS EVALUADAS EN SERVIDOR (evaluateAndPersistBadges)", size=11.5, weight="700", color=INK, mono=True)
    badges = [
        ("primer_contacto", "1 nivel completado"),
        ("en_orbita", "3 niveles en un planeta"),
        ("estrella_gemela", "1 planeta completo"),
        ("astronauta_veterano", "2 planetas completos"),
        ("explorador_cosmico", "3 planetas (75 palabras)"),
        ("alienigena_experto", "5 aciertos LSC en Repaso"),
        ("territorio_lunar", "5 aciertos Español en Repaso"),
        ("ojo_de_cometa", "3 niveles seguidos sin pistas"),
        ("despegue", "3 correcciones en 1 nivel"),
    ]
    for i, (bid, bdesc) in enumerate(badges):
        col_i = i // 3
        row_i = i % 3
        bx = 74 + col_i * 300
        by = 738 + row_i * 52
        s.rect(bx, by - 14, 282, 42, fill=SURFACE, stroke=LINE, sw=1, rx=4)
        s.text(bx + 10, by + 2, bid, size=10.5, weight="700", color=ACC_BLUE, mono=True)
        s.text(bx + 10, by + 20, bdesc, size=10, color=INK_2)

    # Caja Rachas & Avatares
    s.rect(1000, 678, 520, 214, fill="#FFFFFF", stroke=LINE_DARK, sw=1.2, rx=6)
    s.text(1018, 704, "RACHAS, ALFABETO Y RECOMPENSAS", size=11.5, weight="700", color=INK, mono=True)
    extra = [
        "• Racha diaria (streakDays): días UTC consecutivos hasta hoy/ayer.",
        "• Avatares por nivel (1..15): AVATAR_REWARDS_BY_LEVEL desbloquea",
        "  3-4 ítems por nivel (peinado, ojos, boca, ropa, accesorios).",
        "• Alfabeto español: 27 letras (A-Z + Ñ) + 5 vocales con tilde (Á..Ú).",
        "• Matching en deletreo: sensible a tildes y Ñ (Á ≠ A, Ñ ≠ N).",
    ]
    for i, el in enumerate(extra):
        s.text(1018, 738 + i * 30, el, size=10.8, color=INK_2)

    s.add_footer("PE-DOC-08 · Fuentes: apps/mobile/lib/core/router/app_router.dart, word_catalog.dart, apps/api/src/lib/progress.ts")
    return s.build()


def render_svgs_to_png(items: list[tuple[str, str]]) -> None:
    """Guarda los .svg y los captura en PNG 2x usando Edge/Chromium vía Playwright."""
    with sync_playwright() as p:
        browser = None
        for channel in ("msedge", "chrome", None):
            try:
                kwargs = {"channel": channel} if channel else {}
                browser = p.chromium.launch(**kwargs)
                break
            except Exception:
                continue
        if browser is None:
            raise RuntimeError("No se encontró navegador Chromium/Edge para renderizar SVG.")

        page = browser.new_page(viewport={"width": 1920, "height": 1280}, device_scale_factor=2)
        for name, svg_markup in items:
            svg_path = SVG_DIR / f"{name}.svg"
            png_path = PNG_DIR / f"{name}.png"
            svg_path.write_text(svg_markup, encoding="utf-8")

            html = (
                "<!doctype html><html><head><meta charset='utf-8'>"
                "<style>html,body{margin:0;padding:0;background:#fff;display:inline-block;}</style>"
                f"</head><body>{svg_markup}</body></html>"
            )
            page.set_content(html, wait_until="load")
            loc = page.locator("svg").first
            box = loc.bounding_box()
            if box:
                page.set_viewport_size({"width": int(box["width"]) + 4, "height": int(box["height"]) + 4})
            loc.screenshot(path=str(png_path))
            print(f"Generado SVG+PNG: {png_path.name}")
        browser.close()


def main() -> None:
    PNG_DIR.mkdir(parents=True, exist_ok=True)
    SVG_DIR.mkdir(parents=True, exist_ok=True)

    generators = [
        ("01_infraestructura_cloud", build_01_infraestructura_cloud),
        ("02_topologia_red", build_02_topologia_red),
        ("03_esquema_electronico_esp32", build_03_esquema_electronico_esp32),
        ("04_esquema_leds_y_animaciones", build_04_esquema_leds_y_animaciones),
        ("05_maquina_estados_esp32", build_05_maquina_estados_esp32),
        ("06_flujo_sesion_ensenanza", build_06_flujo_sesion_ensenanza),
        ("07_modelo_datos_y_api", build_07_modelo_datos_y_api),
        ("08_arquitectura_app_flutter", build_08_arquitectura_app_flutter),
    ]
    items = [(name, fn()) for name, fn in generators]
    render_svgs_to_png(items)


if __name__ == "__main__":
    main()

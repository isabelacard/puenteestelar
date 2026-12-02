// Puente Estelar — Caja ESP32
//
// La app es la fuente de verdad. La caja solo pinta lo que la app le dice:
//   - MODO (estable, uno por etapa): ESPERA, GUIA, NINO, VALIDAR
//   - EFECTO (una vez, encima del modo): BIEN, MAL, WIN, TEST
// Al terminar un efecto, la caja vuelve al modo vigente (aunque el modo haya
// cambiado durante el efecto). Los botones solo cuentan en modo VALIDAR, y la
// caja no anima nada al pulsarlos: espera el veredicto BIEN/MAL de la app.
//
// Conexion: WiFi -> WebSocket a la sala de la API (/ws/box-default). No hace
// falta el PC con esp32-bridge.mjs; el Serial sigue sirviendo para probar a
// mano desde el monitor serie.
//
// Primera vez (o sin red guardada): la caja crea el WiFi "PuenteEstelar-Caja"
// (clave "puente123"). Conectate con el celular y se abre la pagina de
// configuracion: elige el WiFi, escribe la clave y la URL del servidor.
// Para olvidar la red guardada: en espera (ola azul), manten pulsados los dos
// botones 8 segundos; los rojos se encienden uno a uno y la caja reinicia con
// el portal. Durante el juego no hace nada.
//
// Librerias (Arduino IDE > Gestor de librerias):
//   - "WiFiManager" de tzapu
//   - "WebSockets" de Markus Sattler (Links2004)
//
// Luces de conexion (en modo ESPERA, mientras no hay servidor):
//   - los 4 azules parpadean juntos: portal de configuracion abierto
//   - un azul parpadea solo: buscando WiFi o servidor
//
// Comandos (WebSocket {"type":"esp32_cmd","cmd":"..."} o Serial 115200):
//   0 | ESPERA | MODO:ESPERA        -> espera (ola azul)
//   1 | SLOT:1 | MODO:GUIA          -> turno cuidador, mazo dactilologico
//   2 | SLOT:2 | MODO:NINO          -> turno nino, mazo abecedario
//   VALIDAR | MODO:VALIDAR          -> botones armados (verde/rojo alternan)
//   BIEN | MAL | WIN | TEST | PING
//
// Eventos (JSON, a la sala y al Serial):
//   {"evt":"READY","slots":2}
//   {"evt":"SLOT","val":1,"modo":"GUIA"}
//   {"evt":"BTN","res":"BIEN","slot":0}
//   {"evt":"PONG","slot":0,"modo":"VALIDAR"}
// Las lineas que empiezan con '#' son logs (solo Serial).

#include <WiFi.h>
#include <WiFiManager.h>
#include <WebSocketsClient.h>
#include <Preferences.h>

// URL por defecto (API desplegada). Para la API en tu PC usa en el portal:
//   ws://<IP del PC>:8787/ws/box-default   (con npm run api:dev:lan)
const char* SERVIDOR_POR_DEFECTO = "wss://puenteestelar-api.danielmax547.workers.dev/ws/box-default";
const char* AP_NOMBRE = "PuenteEstelar-Caja";
const char* AP_CLAVE = "puente123";

const int N_SEL = 4;                            // azules por mazo
const int SEL1_PINS[N_SEL] = {25, 13, 4, 5};    // azules: mazo dactilologico (cuidador)
const int SEL2_PINS[N_SEL] = {26, 23, 2, 15};   // azules: mazo abecedario (nino)
const int OK_PINS[4]   = {27, 22, 21, 19};      // verdes
const int NO_PINS[4]   = {14, 18, 17, 16};      // rojos

const int N_LEDS = 16;
const int ALL_LEDS[N_LEDS] = {
  25, 13, 4, 5,
  26, 23, 2, 15,
  27, 22, 21, 19,
  14, 18, 17, 16
};

const int BTN_OK = 32;
const int BTN_NO = 33;

enum Modo { M_ESPERA, M_GUIA, M_NINO, M_VALIDAR };
enum Efecto { E_NINGUNO, E_BOOT, E_TRANSICION, E_OK, E_ERROR, E_VICTORIA, E_TEST };

Modo modo = M_ESPERA;
Efecto efecto = E_NINGUNO;
unsigned long modoInicio = 0;
unsigned long efectoInicio = 0;

// Botones armados solo en VALIDAR. Tras una pulsacion se desarman hasta que
// llegue el veredicto o un modo nuevo; si no llega nada, se rearman solos.
bool botonesArmados = false;
unsigned long pulsadoEn = 0;
const unsigned long REARME_MS = 4000;

struct Boton {
  int pin;
  bool estable;
  bool ultimaLectura;
  unsigned long ultimoCambio;
};

Boton btnOk = {BTN_OK, HIGH, HIGH, 0};
Boton btnNo = {BTN_NO, HIGH, HIGH, 0};
const unsigned long DEBOUNCE_MS = 45;

String cmdBuffer = "";

WiFiManager wm;
WebSocketsClient ws;
Preferences prefs;
char servidor[128];
WiFiManagerParameter paramServidor("servidor", "URL del servidor (ws:// o wss://)", "", 127);
bool wsConectado = false;
bool wsIniciado = false;

// --- Utilidades ---

// Todo evento sale por WebSocket (si hay conexion) y por Serial.
void emitir(String json) {
  Serial.println(json);
  if (wsConectado) ws.sendTXT(json);
}

int slotDeModo(Modo m) {
  if (m == M_GUIA) return 1;
  if (m == M_NINO) return 2;
  return 0;
}

const char* nombreModo(Modo m) {
  switch (m) {
    case M_GUIA: return "GUIA";
    case M_NINO: return "NINO";
    case M_VALIDAR: return "VALIDAR";
    default: return "ESPERA";
  }
}

void setAllLeds(bool on) {
  for (int i = 0; i < N_LEDS; i++) digitalWrite(ALL_LEDS[i], on ? HIGH : LOW);
}

void setGroup(const int* pins, int count, bool on) {
  for (int i = 0; i < count; i++) digitalWrite(pins[i], on ? HIGH : LOW);
}

void showActiveSelector(bool on) {
  setGroup(SEL1_PINS, N_SEL, on && modo == M_GUIA);
  setGroup(SEL2_PINS, N_SEL, on && modo == M_NINO);
}

// --- Cambios de estado ---

void iniciarEfecto(Efecto e) {
  efecto = e;
  efectoInicio = millis();
  setAllLeds(false);
}

void fijarModo(Modo nuevo) {
  if (nuevo == modo) return;
  modo = nuevo;
  modoInicio = millis();
  botonesArmados = (modo == M_VALIDAR);

  emitir(String("{\"evt\":\"SLOT\",\"val\":") + slotDeModo(modo) +
         ",\"modo\":\"" + nombreModo(modo) + "\"}");

  // Un efecto en curso (acierto, error, victoria) no se corta: al terminar
  // ya pinta el modo nuevo.
  if (efecto == E_NINGUNO) {
    if (modo == M_GUIA || modo == M_NINO) iniciarEfecto(E_TRANSICION);
    else setAllLeds(false);
  }
}

void veredicto(bool aprobado) {
  botonesArmados = false;
  iniciarEfecto(aprobado ? E_OK : E_ERROR);
}

// --- Animaciones no bloqueantes ---

// Devuelve true mientras el efecto siga en curso.
bool pintarEfecto(unsigned long t) {
  switch (efecto) {
    case E_BOOT: {
      if (t < N_LEDS * 80) {
        int limite = t / 80;
        for (int i = 0; i < N_LEDS; i++) digitalWrite(ALL_LEDS[i], i <= limite ? HIGH : LOW);
        return true;
      }
      if (t < N_LEDS * 80 + 400) {
        setAllLeds(((t - N_LEDS * 80) / 100) % 2 == 0);
        return true;
      }
      emitir("{\"evt\":\"READY\",\"slots\":2}");
      return false;
    }

    case E_TRANSICION: {
      if (t < 600) {
        showActiveSelector((t / 100) % 2 == 0);
        return true;
      }
      return false;
    }

    case E_OK: {
      showActiveSelector(true);
      if (t < 480) {
        int nivel = t / 120;
        for (int i = 0; i < 4; i++) digitalWrite(OK_PINS[i], i <= nivel ? HIGH : LOW);
        return true;
      }
      if (t < 1800) {
        setGroup(OK_PINS, 4, ((t - 480) / 220) % 2 == 0);
        return true;
      }
      return false;
    }

    case E_ERROR: {
      showActiveSelector(true);
      if (t < 1200) {
        bool parA = (t / 150) % 2 == 0;
        digitalWrite(NO_PINS[0], parA);
        digitalWrite(NO_PINS[2], parA);
        digitalWrite(NO_PINS[1], !parA);
        digitalWrite(NO_PINS[3], !parA);
        return true;
      }
      if (t < 1800) {
        setGroup(NO_PINS, 4, true);
        return true;
      }
      return false;
    }

    case E_VICTORIA: {
      const int ruleta[12] = {
        SEL1_PINS[0], SEL1_PINS[1], SEL1_PINS[2], SEL1_PINS[3],
        SEL2_PINS[0], SEL2_PINS[1], SEL2_PINS[2], SEL2_PINS[3],
        OK_PINS[3], OK_PINS[2], OK_PINS[1], OK_PINS[0]
      };
      if (t < 1920) {
        int idx = (t / 80) % 12;
        for (int i = 0; i < 12; i++) digitalWrite(ruleta[i], i == idx ? HIGH : LOW);
        return true;
      }
      if (t < 2400) {
        setGroup(OK_PINS, 4, true);
        setGroup(SEL1_PINS, N_SEL, true);
        setGroup(SEL2_PINS, N_SEL, true);
        return true;
      }
      return false;
    }

    case E_TEST: {
      int idx = t / 150;
      if (idx < N_LEDS) {
        for (int i = 0; i < N_LEDS; i++) digitalWrite(ALL_LEDS[i], i == idx ? HIGH : LOW);
        return true;
      }
      emitir("{\"evt\":\"TEST_OK\"}");
      return false;
    }

    default:
      return false;
  }
}

void pintarModo(unsigned long t) {
  switch (modo) {
    case M_ESPERA: {
      setGroup(OK_PINS, 4, false);
      setGroup(NO_PINS, 4, false);
      if (!wsConectado) {
        // Sin servidor: indicador de conexion en lugar de la ola.
        bool on = (millis() / 500) % 2 == 0;
        bool portal = wm.getConfigPortalActive();
        setGroup(SEL1_PINS, N_SEL, portal && on);
        setGroup(SEL2_PINS, N_SEL, portal && on);
        digitalWrite(SEL1_PINS[0], on);
        break;
      }
      // Ola por los 8 azules: primero el mazo 1, luego el mazo 2.
      int paso = (t / 140) % (N_SEL * 2);
      for (int i = 0; i < N_SEL; i++) {
        digitalWrite(SEL1_PINS[i], paso == i);
        digitalWrite(SEL2_PINS[i], paso == N_SEL + i);
      }
      break;
    }

    case M_GUIA:
    case M_NINO:
      showActiveSelector(true);
      setGroup(OK_PINS, 4, false);
      setGroup(NO_PINS, 4, false);
      break;

    case M_VALIDAR: {
      setGroup(SEL1_PINS, N_SEL, false);
      setGroup(SEL2_PINS, N_SEL, false);
      if (botonesArmados) {
        // Invitacion a pulsar: verde y rojo se turnan cada 600 ms.
        bool verde = (t / 600) % 2 == 0;
        setGroup(OK_PINS, 4, verde);
        setGroup(NO_PINS, 4, !verde);
      } else {
        // Pulsado, esperando veredicto de la app: ambos parpadean rapido.
        bool on = (t / 120) % 2 == 0;
        setGroup(OK_PINS, 4, on);
        setGroup(NO_PINS, 4, on);
      }
      break;
    }
  }
}

void actualizarLuces() {
  if (efecto != E_NINGUNO) {
    if (pintarEfecto(millis() - efectoInicio)) return;
    efecto = E_NINGUNO;
    setAllLeds(false);
  }
  pintarModo(millis() - modoInicio);
}

// --- Botones ---

bool botonPresionado(Boton& b) {
  bool lectura = digitalRead(b.pin);
  if (lectura != b.ultimaLectura) {
    b.ultimoCambio = millis();
    b.ultimaLectura = lectura;
  }
  if ((millis() - b.ultimoCambio) >= DEBOUNCE_MS && lectura != b.estable) {
    b.estable = lectura;
    if (b.estable == LOW) return true;
  }
  return false;
}

void manejarBoton(bool aprobado) {
  if (!botonesArmados || efecto == E_BOOT) {
    Serial.print("# boton ignorado en modo ");
    Serial.println(nombreModo(modo));
    return;
  }
  botonesArmados = false;
  pulsadoEn = millis();
  emitir(String("{\"evt\":\"BTN\",\"res\":\"") + (aprobado ? "BIEN" : "MAL") +
         "\",\"slot\":" + slotDeModo(modo) + "}");
}

// --- Comandos ---

void procesarComando(String cmd) {
  cmd.trim();
  cmd.toUpperCase();
  if (cmd.length() == 0) return;

  if (cmd == "0" || cmd == "IDLE" || cmd == "ESPERA" || cmd == "MODO:ESPERA") fijarModo(M_ESPERA);
  else if (cmd == "1" || cmd == "SLOT:1" || cmd == "MODO:1" || cmd == "MODO:GUIA") fijarModo(M_GUIA);
  else if (cmd == "2" || cmd == "SLOT:2" || cmd == "MODO:2" || cmd == "MODO:NINO") fijarModo(M_NINO);
  else if (cmd == "VALIDAR" || cmd == "MODO:VALIDAR") fijarModo(M_VALIDAR);
  else if (cmd == "OK" || cmd == "BIEN") veredicto(true);
  else if (cmd == "NO" || cmd == "ERR" || cmd == "MAL") veredicto(false);
  else if (cmd == "WIN" || cmd == "VICTORIA") iniciarEfecto(E_VICTORIA);
  else if (cmd == "TEST") iniciarEfecto(E_TEST);
  else if (cmd == "PING") {
    emitir(String("{\"evt\":\"PONG\",\"slot\":") + slotDeModo(modo) +
           ",\"modo\":\"" + nombreModo(modo) + "\"}");
  } else {
    Serial.print("# comando desconocido: ");
    Serial.println(cmd);
  }
}

void leerSerial() {
  while (Serial.available()) {
    char c = Serial.read();
    if (c == '\n' || c == '\r') {
      procesarComando(cmdBuffer);
      cmdBuffer = "";
    } else if (cmdBuffer.length() < 32) {
      cmdBuffer += c;
    }
  }
}

// --- Red ---

// Saca "cmd" de {"type":"esp32_cmd","cmd":"SLOT:1"}. La sala tambien reenvia
// eventos de otros (NFC del telefono, etc.): esos se ignoran.
void manejarMensajeWs(const char* texto) {
  String msg(texto);
  if (msg.indexOf("\"esp32_cmd\"") < 0) return;
  int k = msg.indexOf("\"cmd\"");
  if (k < 0) return;
  int ini = msg.indexOf('"', msg.indexOf(':', k) + 1);
  int fin = msg.indexOf('"', ini + 1);
  if (ini < 0 || fin < 0) return;
  procesarComando(msg.substring(ini + 1, fin));
}

void eventoWs(WStype_t tipo, uint8_t* payload, size_t largo) {
  switch (tipo) {
    case WStype_CONNECTED:
      wsConectado = true;
      Serial.println("# WS conectado");
      // Al recibir READY, la app reenvia el modo de la etapa actual.
      emitir("{\"evt\":\"READY\",\"slots\":2}");
      break;
    case WStype_DISCONNECTED:
      if (wsConectado) Serial.println("# WS desconectado, reintentando");
      wsConectado = false;
      break;
    case WStype_TEXT:
      manejarMensajeWs((const char*)payload);
      break;
    default:
      break;
  }
}

// ws[s]://host[:puerto]/ruta
void iniciarWebSocket() {
  String url(servidor);
  bool ssl = url.startsWith("wss://");
  int desde = url.indexOf("://");
  if (desde < 0) {
    Serial.print("# URL de servidor invalida: ");
    Serial.println(url);
    wsIniciado = true; // no reintentar en cada loop
    return;
  }
  String resto = url.substring(desde + 3);
  int barra = resto.indexOf('/');
  String hostPuerto = barra < 0 ? resto : resto.substring(0, barra);
  String ruta = barra < 0 ? String("/ws/box-default") : resto.substring(barra);
  int dosPuntos = hostPuerto.indexOf(':');
  String host = dosPuntos < 0 ? hostPuerto : hostPuerto.substring(0, dosPuntos);
  int puerto = dosPuntos < 0 ? (ssl ? 443 : 80) : hostPuerto.substring(dosPuntos + 1).toInt();

  Serial.print("# Conectando a ");
  Serial.println(url);
  if (ssl) ws.beginSSL(host.c_str(), puerto, ruta.c_str());
  else ws.begin(host.c_str(), puerto, ruta.c_str());
  ws.onEvent(eventoWs);
  ws.setReconnectInterval(3000);
  ws.enableHeartbeat(15000, 3000, 2);
  wsIniciado = true;
}

void guardarParametros() {
  strncpy(servidor, paramServidor.getValue(), sizeof(servidor) - 1);
  servidor[sizeof(servidor) - 1] = '\0';
  prefs.putString("servidor", servidor);
  Serial.print("# Servidor guardado: ");
  Serial.println(servidor);
}

void iniciarRed() {
  prefs.begin("caja", false);
  String guardado = prefs.getString("servidor", SERVIDOR_POR_DEFECTO);
  strncpy(servidor, guardado.c_str(), sizeof(servidor) - 1);
  servidor[sizeof(servidor) - 1] = '\0';
  paramServidor.setValue(servidor, 127);

  // Ambos botones pulsados al encender: olvidar el WiFi guardado.
  if (digitalRead(BTN_OK) == LOW && digitalRead(BTN_NO) == LOW) {
    Serial.println("# Borrando WiFi guardado");
    wm.resetSettings();
  }

  WiFi.mode(WIFI_STA);
  wm.addParameter(&paramServidor);
  wm.setSaveParamsCallback(guardarParametros);
  wm.setConfigPortalBlocking(false); // las luces siguen animando
  wm.setConnectTimeout(20);
  if (wm.autoConnect(AP_NOMBRE, AP_CLAVE)) {
    Serial.print("# WiFi conectado, IP ");
    Serial.println(WiFi.localIP());
  } else {
    Serial.print("# Portal de configuracion abierto: ");
    Serial.println(AP_NOMBRE);
  }
}

// Los dos botones pulsados 8 s, solo en modo ESPERA: olvidar el WiFi y
// reiniciar con el portal abierto. Durante el juego (GUIA, NINO, VALIDAR) no
// hace nada. Los rojos se encienden uno a uno como cuenta atras; soltar
// cualquiera de los dos botones antes de tiempo lo cancela.
const unsigned long BORRADO_MS = 8000;
unsigned long ambosDesde = 0;

// Pinta la cuenta atras encima de la animacion de espera.
void pintarCuentaBorrado() {
  if (ambosDesde == 0) return;
  int encendidos = (millis() - ambosDesde) * 4 / BORRADO_MS + 1;
  for (int i = 0; i < 4; i++) digitalWrite(NO_PINS[i], i < encendidos ? HIGH : LOW);
}

void revisarBorradoWifi() {
  bool ambos = digitalRead(BTN_OK) == LOW && digitalRead(BTN_NO) == LOW;
  if (!ambos || modo != M_ESPERA || efecto != E_NINGUNO) {
    if (ambosDesde != 0) Serial.println("# Borrado de WiFi cancelado");
    ambosDesde = 0;
    return;
  }
  if (ambosDesde == 0) {
    ambosDesde = millis();
    Serial.println("# Manten los dos botones 8 s para borrar el WiFi");
    return;
  }
  if (millis() - ambosDesde < BORRADO_MS) return;

  Serial.println("# Borrando WiFi guardado y reiniciando");
  for (int i = 0; i < 6; i++) {
    setGroup(NO_PINS, 4, i % 2 == 0);
    delay(150);
  }
  wm.resetSettings();
  delay(200);
  ESP.restart();
}

// --- Arranque ---

void setup() {
  Serial.begin(115200);
  for (int i = 0; i < N_LEDS; i++) {
    pinMode(ALL_LEDS[i], OUTPUT);
    digitalWrite(ALL_LEDS[i], LOW);
  }
  pinMode(BTN_OK, INPUT_PULLUP);
  pinMode(BTN_NO, INPUT_PULLUP);

  iniciarRed();

  Serial.println("# Puente Estelar listo. Comandos: 0/1/2, VALIDAR, BIEN, MAL, WIN, TEST, PING");
  modoInicio = millis();
  iniciarEfecto(E_BOOT);
}

void loop() {
  wm.process();
  if (WiFi.status() == WL_CONNECTED) {
    if (!wsIniciado) iniciarWebSocket();
    ws.loop();
  }
  leerSerial();

  if (botonPresionado(btnOk)) manejarBoton(true);
  if (botonPresionado(btnNo)) manejarBoton(false);
  revisarBorradoWifi();

  // Si la app no respondio a la pulsacion, rearmar para no bloquear la caja.
  if (modo == M_VALIDAR && !botonesArmados && efecto == E_NINGUNO &&
      millis() - pulsadoEn > REARME_MS) {
    botonesArmados = true;
  }

  actualizarLuces();
  pintarCuentaBorrado();
}

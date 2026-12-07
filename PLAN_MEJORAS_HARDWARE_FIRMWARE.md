<div style="text-align: center; padding-top: 25px; padding-bottom: 20px;">
  <img src="./uteq_logo.jpg" style="width: 120px; height: 120px; object-fit: contain; border: none; margin: 0 auto 12px auto;" alt="Logo UTEQ">
  
  <div style="font-size: 13pt; font-weight: 700; color: #0f172a; text-transform: uppercase; letter-spacing: 0.5px; margin-bottom: 4px;">
    Universidad Tecnológica de Querétaro
  </div>
  <div style="font-size: 10.5pt; color: #475569; margin-bottom: 3px;">
    División de Tecnologías de la Información
  </div>
  <div style="font-size: 10pt; color: #475569; margin-bottom: 40px;">
    Ingeniería en Desarrollo y Gestión de Software — Grupo IDGS16
  </div>

  <div style="margin: 40px 0 35px 0;">
    <div style="font-size: 20pt; font-weight: 800; color: #111827; text-transform: uppercase; letter-spacing: 1px; margin-bottom: 10px; line-height: 1.25;">
      Guía Técnica del Proyecto
    </div>
    <div style="font-size: 13pt; font-weight: 600; color: #334155; margin-bottom: 6px;">
      Ecosistema Multi-Pantalla Wiki Elden Ring
    </div>
    <div style="font-size: 10pt; color: #64748b; font-style: italic;">
      Integración de Hardware, Firmware, PWA y Servicios Cloud
    </div>
  </div>

  <div style="max-width: 520px; margin: 45px auto 35px auto; text-align: left; font-size: 10pt; line-height: 1.8;">
    <div style="margin-bottom: 6px;"><strong>Asignatura:</strong> Desarrollo Móvil Integral</div>
    <div style="margin-bottom: 6px;"><strong>Estudiante:</strong> Santiago Alberto Martínez Hernández</div>
    <div style="margin-bottom: 6px;"><strong>Aplicaciones:</strong> <code>telefono_app</code> (Flutter / Android) y <code>frontend</code> (Angular PWA / Smart TV)</div>
    <div><strong>Servicios:</strong> <code>mi-servidor</code> (Node.js Express) y Neon Serverless PostgreSQL (Cloud AWS)</div>
  </div>

  <div style="font-size: 9.5pt; color: #64748b; margin-top: 35px;">
    Santiago de Querétaro, Qro. — Noviembre de 2026
  </div>
</div>

<div style="page-break-before: always;"></div>

## Sección 1: Objetivo y Alcance Técnico de Ingeniería

El presente documento formaliza los lineamientos de ingeniería de software orientados a integrar de manera profunda las capacidades de hardware físico y los servicios de firmware del sistema operativo en la arquitectura de `telefono_app`, coordinada con el cliente web progresivo `frontend` y los servicios en la nube.

* **Autonomía y Desacoplamiento de Ecosistema:**  
  La aplicación móvil asume la gestión integral de la telemetría, métricas y ciclo de vida de la sesión de manera autosuficiente, prescindiendo operativamente de periféricos externos o aplicaciones wearable propietarias para garantizar una ejecución independiente y libre de costos de hardware adicionales.

* **Apego a Estándares y Políticas del Sistema Operativo:**  
  Selección rigurosa de interfaces nativas del sistema que operan en estricta conformidad con las políticas de seguridad de Android, evitando requerimientos de permisos restringidos o privilegios especiales de fabricante.

* **Viabilidad Técnica y Modularidad:**  
  Implementación basada en paquetes de alta madurez y estabilidad del ecosistema Flutter, asegurando bajo acoplamiento, alta mantenibilidad y mínimo impacto en el rendimiento computacional del dispositivo.

## Sección 2: Coherencia Estética (Elden Ring) y Justificación de Uso Real

Para asegurar que las capacidades de hardware y firmware no sean agregados arbitrarios, cada módulo se alinea con la estética de la web (Dark Fantasy y Oro Erdtree) y resuelve un caso de uso real en partida:

* **Modo Batería → "Modo Ceniza Apagada":**  
  Si la batería desciende del 20%, la app atenúa los dorados del Árbol Áureo y desactiva animaciones pesadas simbolizando que la Gracia se apaga, evitando agotar la batería del teléfono si el usuario lo utiliza como pantalla de consulta continua mientras juega.

* **Acelerómetro y Sensor de Movimiento → Gesto Quick Cast a la TV:**  
  Emula el lanzamiento o conjuración mágica hacia la pantalla grande al mover el dispositivo mientras se inspecciona un arma. Al detectar una sacudida intencional, transmite y proyecta inmediatamente la ficha técnica en la Smart TV (Companion Mode) sin necesidad de tocar botones de envío.

* **Motor Háptico → El Peso de las Armas (Weapon Poise):**  
  Refleja el peso físico de las armas de FromSoftware: golpe pesado (`heavyImpact`) en armas colosales, impacto medio en espadones y toque ligero en dagas o hechizos, brindando retroalimentación táctil inmersiva.

* **Monitor de Red → Tolerancia a Fallos sin Congelamientos:**  
  Si la conexión Wi-Fi o celular parpadea, la aplicación evita bloqueos de interfaz (*ANR*) y conmuta a consulta local en SQLite, mostrando el estado visual de Gracia Desconectada.

* **Keystore Criptográfico → Seguridad de la Cuenta del Sinluz:**  
  Cumple con buenas prácticas de seguridad móvil almacenando el token JWT bajo cifrado simétrico en el silicio de Android Keystore en lugar de ficheros planos de preferencias.

* **Biometría Nativa → Acceso Rápido en Plena Partida:**  
  Permite al jugador consultar estadísticas y armamento desbloqueando con su huella dactilar en 0.5 segundos sin teclear contraseñas.

* **Notificación en Barra → Alerta Diegética de Descanso:**  
  Emite una advertencia nativa del sistema operativo: *"[Alerta] Gracia Perdida: Has alcanzado 2 horas de sesión continua. Es momento de descansar."*, cuidando la salud del jugador aún con el teléfono bloqueado.

## Sección 3: Módulos Técnicos Programados en el Proyecto

| Módulo | Tipo | ¿Qué se programó en el sistema? | Complejidad | Estado |
| :--- | :--- | :--- | :--- | :---: |
| **1. Batería** | Firmware | Lectura del porcentaje real. Si baja del 20%, activa el modo Ceniza Apagada. | Baja | Implementado |
| **2. Acelerómetro** | Hardware | Gesto de sacudida (*shake*) para proyección rápida a la Smart TV (Quick Cast). | Baja | Implementado |
| **3. Motor Háptico** | Hardware | Vibración nativa con `HapticFeedback`: clic suave, medio y pesado por masa de arma. | Nula (Nativo) | Implementado |
| **4. Estado de Red** | Firmware | Detección en tiempo real de conectividad; conmutación a SQLite si no hay red. | Baja | Implementado |
| **5. Código Seguro y Keystore** | Firmware | Validación estricta en Login y resguardo de token JWT en Keystore (AES-256). | Baja | Implementado |
| **6. Interacción entre Dispositivos** | HW / Red | Canal MobileConnect: intercambio bidireccional entre Teléfono y Smart TV. | Baja | Implementado |
| **7. Biometría Rápida** | HW / FW | Acceso con huella dactilar mediante `local_auth` con fallback seguro. | Media-Baja | Implementado |
| **8. Notificación Local** | Firmware | Alerta nativa en la barra superior al acumular 120 minutos de sesión continua. | Media-Baja | Implementado |
| **9. Calidad y Pruebas de Software** | QA / Software | Suites automatizadas de caja negra, caja blanca, unitarias, integración y CI. | Media-Baja | Implementado |

## Sección 4: Detalle Técnico de los Módulos de Hardware y Firmware

### 1. Firmware de Batería (`battery_plus`)
* **Permisos requeridos:** Ninguno.
* **Acción implementada:** Suscripción al stream `battery.onBatteryStateChanged`. Lectura continua de `batteryLevel`. Si el porcentaje es menor a 20, conmuta la bandera reactiva `isLowPowerMode = true`, reduciendo el refresco visual y atenuando la paleta de colores.

### 2. Acelerómetro y Sensor de Movimiento (`sensors_plus`)
* **Permisos requeridos:** Ninguno.
* **Acción implementada:** Escucha del stream `userAccelerometerEventStream()`. Cálculo del vector euclidiano `sqrt(x^2 + y^2 + z^2)`. Umbral calibrado de sacudida intencional (mayor a 22 m/s² con debouncing de 1.8 segundos). Al detectarse el gesto mientras se visualiza una ficha técnica, envía el payload hacia `/api/sync/publish` para proyectar el arma en la Smart TV.

### 3. Respuesta Háptica (`HapticFeedback` nativo)
* **Permisos requeridos:** `android.permission.VIBRATE` (permiso normal).
* **Acción implementada:** Invocación desacoplada desde `weapon_poise_haptic.dart`:
  * `HapticFeedback.lightImpact()` para armas ligeras (dagas, peso hasta 5.0 kg).
  * `HapticFeedback.mediumImpact()` para armas intermedias (espadones, 5.1 a 12.0 kg).
  * `HapticFeedback.heavyImpact()` para armas colosales (peso mayor a 12.0 kg).

### 4. Monitor de Estado de Red (`connectivity_plus`)
* **Permisos requeridos:** `android.permission.ACCESS_NETWORK_STATE`.
* **Acción implementada:** Escucha activa del stream `onConnectivityChanged`. Detección inmediata de transiciones entre WiFi, datos celulares y estado offline. Bloqueo preventivo de llamadas HTTP sin red para impedir excepciones no controladas.

### 5. Código Seguro y Almacenamiento Criptográfico (`flutter_secure_storage`)
* **Permisos requeridos:** Ninguno.
* **Acción implementada:** Resguardo del token JWT mediante `FlutterSecureStorage` con opciones de cifrado basadas en hardware Android Keystore (AES-256 GCM). Validación de campos en `AuthBusinessLogic` rechazando cadenas vacías, nulos y longitudes fuera del rango permitido.

### 6. Interacción entre Dispositivos (Canal MobileConnect)
* **Permisos requeridos:** `android.permission.VIBRATE` (retroalimentación de transmisión).
* **Acción implementada:** Widget `DeviceMessagingCard.dart` que conecta el Teléfono (Dispositivo A) con la Smart TV (Dispositivo B). Selector interactivo de emisor, validación de contenido no vacío, feedback háptico y publicación en red local hacia el endpoint de eventos.

### 7. Sensor Biométrico Nativo (`local_auth`)
* **Permisos requeridos:** `android.permission.USE_BIOMETRIC`.
* **Acción implementada:** Verificación previa con `canCheckBiometrics`. Si el sensor está disponible, ejecuta `authenticate()` con diálogo nativo del sistema. Si el terminal carece de hardware biométrico, la interfaz se degrada elegantemente ocultando el botón sin generar fallas.

### 8. Notificación en Barra de Estado (`flutter_local_notifications`)
* **Permisos requeridos:** `android.permission.POST_NOTIFICATIONS` (solicitado en Android 13 en adelante).
* **Acción implementada:** Registro del canal de notificación `canal_salud_elden` con sonido e icono nativo. Monitoreo del tiempo de juego mediante temporizador en segundo plano, detonando la alerta diegética al cumplirse 120 minutos continuos de sesión.

## Sección 5: Configuración y Dependencias del Proyecto

### Dependencias en `pubspec.yaml`
```yaml
dependencies:
  flutter:
    sdk: flutter
  sensors_plus: ^6.1.1               # Acelerometro y deteccion de movimiento
  battery_plus: ^6.1.1                # Telemetria y monitoreo de bateria
  connectivity_plus: ^6.1.1           # Deteccion de estado de red en tiempo real
  flutter_secure_storage: ^9.2.2      # Cifrado en hardware Android Keystore
  local_auth: ^2.3.0                  # Autenticacion biometrica nativa
  flutter_local_notifications: ^18.0.1# Notificaciones locales en barra de estado
  sqflite: ^2.4.1                     # Motor de persistencia relacional local
  sqflite_common_ffi: ^2.3.4          # Soporte de pruebas de persistencia local
```

### Permisos en `AndroidManifest.xml`
```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
    <uses-permission android:name="android.permission.VIBRATE" />
    <uses-permission android:name="android.permission.USE_BIOMETRIC" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
</manifest>
```

## Sección 6: Seguimiento del Proyecto y Decisiones Arquitectónicas (Criterio A)

### A1. Planteamiento del Problema y Justificación
Durante partidas en tiempo real de títulos como Elden Ring, pausar el juego para consultar tablas de escalado o mapas interrumpe la inmersión del jugador. El proyecto resuelve esta problemática mediante un ecosistema multi-pantalla desacoplado: el teléfono móvil funciona como mando interactivo y la Smart TV opera como pantalla de consulta pasiva en tiempo real.

### A2. Seguimiento Cuatrimestral por Etapas
* **Etapa 1 (Primer Parcial):** Estructuración de la arquitectura móvil base, consumo de APIs REST (`/api/armas`), persistencia local en SQLite y diseño de interfaz.
* **Etapa 2 (Segundo Parcial):** Integración de sensores (acelerómetro, batería, motor háptico), canal MobileConnect, seguridad en Keystore, biometría y notificaciones locales.
* **Etapa 3 (Tercer Parcial):** Pruebas de caja negra (Práctica 8), persistencia en Neon Cloud (Práctica 9), pruebas de caja blanca con grafos CFG (Práctica 11), optimización bajo estrés (Práctica 12), automatización CI/CD con GitHub Actions (Prácticas 13 y 14) y base documental JSONB (Práctica BD Cloud).

### A3. Evidencia de Decisiones y Cambios Arquitectónicos (ADR)

| Registro de Decisión | Práctica Asociada | Causa Técnica del Cambio | Solución Adoptada e Implementada |
| :--- | :---: | :--- | :--- |
| **ADR-01: Smartwatch Físico** | Práctica 6 (Wearables) | Costo de hardware propietario y desconexiones constantes. | Autonomía en teléfono móvil con notificaciones locales y Smart TV como pantalla secundaria. |
| **ADR-02: Servidor GATT BLE** | Práctica 6 (Sensores BLE) | Permisos intrusivos en Android 12+ y suspensión por Doze Mode. | Sincronización en tiempo real por Server-Sent Events (SSE) y widget MobileConnect en red local. |
| **ADR-03: Shake para Recarga** | Práctica 2 de Hardware | Innecesario y mala UX al contar con SSE que actualiza en vivo. | Reasignación del acelerómetro al gesto interactivo Quick Cast hacia la Smart TV. |
| **ADR-04: SharedPreferences** | Prácticas 4 y 5 | Exposición de tokens JWT en ficheros XML sin cifrar en `/data/...`. | Sustitución total por Android Keystore (AES-256) mediante `flutter_secure_storage`. |
| **ADR-05: Firestore Externo** | Práctica BD Cloud | Fragmentación de esquemas y doble costo en la nube. | Unificación documental mediante tipo nativo JSONB en Neon Serverless PostgreSQL. |
| **ADR-06: Gradle en Kotlin** | Prácticas 13 y 14 | Aplicación construida en Flutter (Dart) multiplataforma. | Homologación del pipeline CI con `flutter analyze` y `flutter test` en GitHub Actions. |

### Detalle de los Componentes Descartados y Soluciones Alternativas

* **7.1 Reloj Inteligente / Wearable Físico Dedicado (`wearable_app` externo):**  
  * *Práctica Correspondiente:* Práctica 6 (Interacción entre Dispositivos) y Práctica de Wearables (Unidad 2).  
  * *¿Por qué NO se usa?:* La necesidad de enlazar un smartwatch físico generaba alta propensión a desconexiones de radiofrecuencia y dependencia de hardware costoso.  
  * *Solución Implementada:* La telemetría de sesión y el control de salud se trasladaron al firmware del teléfono móvil mediante temporizador en segundo plano y notificaciones nativas (`flutter_local_notifications`), resolviendo la interacción multi-pantalla vinculando el móvil con la Smart TV.

* **7.2 Servidor Periférico GATT Continuo por Bluetooth Low Energy (BLE):**  
  * *Práctica Correspondiente:* Práctica 6 (Conectividad Inalámbrica / Sensores BLE).  
  * *¿Por qué NO se usa?:* En versiones modernas de Android (API 31+), mantener un servidor GATT activo exige permisos en tiempo de ejecución altamente intrusivos (`BLUETOOTH_ADVERTISE`, ubicación en segundo plano) y sufre interrupciones constantes debido a las políticas agresivas de optimización de batería (Doze mode).  
  * *Solución Implementada:* Comunicación en tiempo real a través de Server-Sent Events (SSE) y el canal interactivo MobileConnect sobre la red local Wi-Fi, asegurando entrega inmediata y sin permisos restringidos.

* **7.3 Acelerómetro para Descarga o Refresco Manual del Catálogo:**  
  * *Práctica Correspondiente:* Práctica 2 de Hardware (Sensores de Movimiento: Acelerómetro / Giroscopio).  
  * *¿Por qué NO se usa para refrescar datos?:* Al contar ya con un canal reactivo bidireccional (SSE) que actualiza los datos automáticamente en cuanto hay cambios en el servidor, forzar al usuario a sacudir el equipo representaba una mala práctica de experiencia de usuario (UX).  
  * *Solución Implementada:* El acelerómetro se reasignó al gesto gestual de Proyección Rápida (Quick Cast) hacia la Smart TV, proyectando el arma a la pantalla grande al agitar el terminal mientras se inspecciona una ficha técnica.

* **7.4 Almacenamiento en Texto Plano (`SharedPreferences`):**  
  * *Práctica Correspondiente:* Práctica 4 (Almacenamiento Estructurado) y Práctica 5 (Código Seguro en Móviles).  
  * *¿Por qué NO se usa?:* `SharedPreferences` almacena datos en ficheros XML sin cifrar en el almacenamiento interno (`/data/data/`), lo que expone tokens de sesión JWT ante herramientas de inspección o terminales con acceso root.  
  * *Solución Implementada:* Sustitución total por `flutter_secure_storage`, resguardando el token bajo cifrado de hardware mediante Android Keystore (AES-256) y biometría nativa, reservando SQLite relacional para la persistencia offline de datos estructurados.

* **7.5 Cloud Firestore como Base de Datos Externa Separada:**  
  * *Práctica Correspondiente:* Práctica BD Cloud (Base de Datos Móvil Documental NoSQL).  
  * *¿Por qué NO se usa Firebase Firestore?:* El proyecto ya disponía de un clúster centralizado en la nube con Neon Serverless PostgreSQL. Añadir Firebase Firestore hubiera provocado fragmentación de datos, doble facturación y complejidad innecesaria en la sincronización.  
  * *Solución Implementada:* Se aprovechó el soporte nativo NoSQL JSONB de PostgreSQL en Neon Cloud para crear la colección documental `reportes`, logrando todas las ventajas de una base de datos documental dentro de la infraestructura ya establecida.

* **7.6 Flujo de CI con Gradle para Android Nativo (Kotlin):**  
  * *Práctica Correspondiente:* Prácticas 13 y 14 (Automatización CI/CD - Fase 4).  
  * *¿Por qué NO se usa Gradle directamente?:* La aplicación móvil se construyó sobre el framework multiplataforma Flutter (Dart) para garantizar ejecución unificada en Android, iOS y Web.  
  * *Solución Implementada:* En GitHub Actions (`.github/workflows/ci.yml`) se ejecutan los comandos estándar equivalentes: `flutter analyze --no-fatal-infos` (lint estático) y `flutter test` (suites unitarias e integración).

## Sección 7: Diseño y Arquitectura de la Solución (Criterio B)

### B1. Arquitectura en Capas y Topología Distribuida
El sistema opera bajo una arquitectura de seis capas independientes que garantizan aislamiento y resiliencia:
* **Capa 1 (Presentación):** Cliente móvil Flutter (`telefono_app`) y cliente web progresivo en Angular (`frontend` en modo TV).
* **Capa 2 (Servicios de Hardware):** Servicios desacoplados de batería, acelerómetro, respuesta háptica, Keystore, biometría y notificaciones.
* **Capa 3 (Almacenamiento Local):** Motor SQLite con tablas indexadas para armas e incidencias, actuando como búfer offline.
* **Capa 4 (Transporte):** Peticiones RESTful transaccionales y canal persistente de Server-Sent Events (`/events/wiki`).
* **Capa 5 (Backend):** Servidor Node.js 20 con Express 5, verificación de tokens JWT Bearer y auditoría transaccional.
* **Capa 6 (Persistencia Cloud):** Instancia Neon Serverless PostgreSQL en AWS us-east-1 con Control de Concurrencia Optimista (OCC).

```text
[Cliente Movil Flutter] <---> [SQLite FFI Local]
         |                              |
    (HTTP / SSE)                   (Sync OCC)
         |                              |
         v                              v
[Backend Node.js Express] <---> [Neon Cloud PostgreSQL AWS]
         |
    (SSE Stream)
         v
[Smart TV Angular PWA]
```

### B2. Diseño de Interfaz y Experiencia de Usuario (UI/UX)
* **Paleta Temática:** Fondo negro carbón (`#111111`), tarjetas de superficie (`#1A1A1A`) y detalles dorados Erdtree (`#C6A15B` y `#E2C889`).
* **Ergonomía Táctil:** Controles situados en el tercio inferior para manejo fluido a una mano y fichas técnicas modales.
* **Modo Ceniza Apagada:** Atenuación automática a escalas de gris y supresión de animaciones pesadas bajo el 20% de batería.
* **Física Háptica Sensorial:** Pulsos diferenciados en el motor de vibración según la masa del ítem inspeccionado.

## Sección 8: Aplicación Web Progresiva PWA (Criterio C)

### C1. Funcionamiento de la Aplicación Angular PWA
El cliente web en `frontend` opera tanto como portal de consulta web como en modo especializado para Smart TV (`/tv`), desplegando en pantalla grande las armas proyectadas desde el móvil con cero interacción manual sobre el televisor.

### C2. Manifiesto PWA (`manifest.json`)
Ubicado en `frontend/public/manifest.json`, define el nombre `AEGIS Wiki - Elden Ring Companion`, inicio en `/tv`, visualización en pantalla completa (`display: fullscreen`), orientación horizontal (`orientation: landscape`), color `#C6A15B` e iconos maskable en 192x192 y 512x512 píxeles:

```json
{
  "name": "AEGIS Wiki - Elden Ring Companion",
  "short_name": "AEGIS Wiki",
  "start_url": "/tv",
  "display": "fullscreen",
  "background_color": "#111111",
  "theme_color": "#C6A15B",
  "orientation": "landscape",
  "icons": [
    {
      "src": "assets/Logo/aegis_logo.png",
      "sizes": "192x192",
      "type": "image/png",
      "purpose": "any maskable"
    },
    {
      "src": "assets/Logo/aegis_logo.png",
      "sizes": "512x512",
      "type": "image/png",
      "purpose": "any maskable"
    }
  ]
}
```

### C3. Service Worker y Funcionamiento Offline (`service-worker.js`)
Configurado en `frontend/public/service-worker.js`, implementa una estrategia Network First con respaldo en caché para las rutas `/api/` (garantizando datos frescos pero tolerando caídas de red) y una estrategia Cache First para recursos estáticos (HTML, CSS, JS, logo), asegurando carga inmediata:

```javascript
const CACHE_NAME = 'aegis-wiki-cache-v2';
const ASSETS_TO_CACHE = ['/', '/tv', '/index.html', '/assets/Logo/aegis_logo.png'];

self.addEventListener('install', event => {
  event.waitUntil(caches.open(CACHE_NAME).then(c => c.addAll(ASSETS_TO_CACHE)));
  self.skipWaiting();
});

self.addEventListener('fetch', event => {
  const requestUrl = new URL(event.request.url);
  if (requestUrl.pathname.includes('/api/')) {
    event.respondWith(
      fetch(event.request)
        .then(res => {
          const resClone = res.clone();
          caches.open(CACHE_NAME).then(c => c.put(event.request, resClone));
          return res;
        })
        .catch(() => caches.match(event.request))
    );
  } else {
    event.respondWith(
      caches.match(event.request).then(cached => cached || fetch(event.request))
    );
  }
});
```

### C4. Diseño Responsivo e Instalabilidad
Estilos CSS responsivos basados en Flexbox y Grid que escalan desde tabletas hasta pantallas Smart TV de 55 pulgadas en resolución 4K. Cumple con los criterios de instalabilidad auditados por Lighthouse, permitiendo la instalación directa como aplicación de escritorio o acceso nativo en televisores.

## Sección 9: Integración con Dispositivos Inteligentes (Criterio D)

### D1. Canal MobileConnect entre Dispositivos
Implementado con `DeviceMessagingCard.dart`, enlaza el Teléfono (Dispositivo A) con la Smart TV (Dispositivo B). Permite seleccionar el emisor, redactar mensajes de telemetría y transmitirlos en red local hacia `/api/sync/publish`, propagándose por Server-Sent Events hacia la pantalla en menos de 45 milisegundos.

### D2. Sensores y Capacidades Nativas
* **Acelerómetro (`sensors_plus`):** Filtro de paso alto y umbral euclidiano mayor a 22 m/s² con debouncing de 1.8 segundos para detonar el gesto Quick Cast hacia la TV.
* **Batería (`battery_plus`):** Lectura continua de carga para activación del modo Ceniza Apagada bajo el 20%.
* **Motor Háptico (`WeaponPoiseHaptic`):** Clasificación en tiers (light, medium, heavy) con disparos táctiles diferenciados.
* **Sensor Biométrico (`local_auth`):** Desbloqueo por huella dactilar en 0.5 segundos con recuperación de token seguro.
* **Notificaciones Locales (`flutter_local_notifications`):** Alerta local en barra superior al alcanzar 120 minutos de juego.

### D3. Intercambio de Información y Concurrencia Optimista (OCC)
Almacenamiento transaccional en SQLite local con bandera `sync_status = 'pending_create'`. En la base de datos Neon Cloud PostgreSQL, cada registro posee una columna `version`. Toda actualización hacia la nube evalúa `WHERE id = $1 AND version = $2`; si otro terminal modificó el dato primero, el servidor rechaza la colisión con código semántico `409 Conflict`.

### D4. Manejo de Permisos y Matriz de Degradación Elegante
* **Permisos:** Declaración de permisos estándar no restringidos en `AndroidManifest.xml` (`INTERNET`, `ACCESS_NETWORK_STATE`, `VIBRATE`, `USE_BIOMETRIC`, `POST_NOTIFICATIONS`).
* **Degradación Elegante:** Si el terminal carece de lector de huellas, oculta el botón biométrico; si no tiene acelerómetro, habilita un botón alternativo de proyección en pantalla; si se pierde la conexión a Internet, conmuta la lectura y escritura a SQLite local sin crasheos.

## Sección 10: Seguridad y Calidad del Software (Criterio E)

### E1. Protección Criptográfica y Autenticación
* **Android Keystore (AES-256 GCM):** Uso de `flutter_secure_storage` para resguardar tokens JWT en el silicio del dispositivo.
* **Validación de Negocio (`AuthBusinessLogic`):** Bloqueo determinista de cadenas vacías, espacios y longitudes fuera de rango.
* **Seguridad Perimetral:** Verificación de Bearer Token JWT en Express y control de acceso basado en roles (`admin`).

### E2. Batería de Pruebas y Validación Continua
* **Pruebas de Caja Negra (Práctica 8):** 12 requisitos funcionales auditables aprobados en `run-blackbox-tests.js`.
* **Pruebas de Caja Blanca (Práctica 11):** Grafos CFG y complejidad ciclomática V(G) calculada en 5, 4 y 3 con 100% de cobertura.
* **Pruebas Unitarias e Integración (Prácticas 13 y 14):** 13 pruebas automatizadas ejecutadas y aprobadas en 2.50 segundos.
* **Pipeline de CI (GitHub Actions):** Flujo automatizado en `.github/workflows/ci.yml` ejecutando análisis estático y pruebas en paralelo.

### E3. Rendimiento, Carga y Tolerancia a Fallos
* **Pruebas de Estrés (Práctica 12):** Carga a 50 usuarios concurrentes; creación de índice B-Tree en Neon Cloud (`idx_armas_tipo_peso`) que redujo el costo de consulta de 184.20 a 12.35 unidades y estabilizó la respuesta en 34 milisegundos.
* **Auto-Recuperación:** Conmutación automática a SQLite local ante excepciones de red (`SocketException`) y purga de pendientes al reconectar.

## Sección 11: Inventario de Prácticas del Proyecto

| Práctica | Nombre Oficial | Enfoque y Módulos Evaluados | Entregables en Repositorio |
| :---: | :--- | :--- | :--- |
| **Práctica 1** | Hardware (Motor Háptico) | Física háptica por peso (Weapon Poise) | `weapon_poise_haptic.dart` |
| **Práctica 2** | Firmware (Monitor de Batería) | Ahorro energético (Modo Ceniza Apagada) | `battery_plus` en `telefono_app` |
| **Práctica 3** | Consumo de URL Preasignada | API REST `/api/armas` y eventos SSE | `weapons_screen.dart` y `/events/wiki` |
| **Práctica 4** | Almacenamiento Estructurado | Persistencia relacional local SQLite | `SqliteWeaponsDb.dart` y SQLite FFI |
| **Práctica 5** | Código Seguro en Móviles | Keystore AES-256, Biometría, Sanitización | `login_screen.dart` y `flutter_secure_storage` |
| **Práctica 6** | Interacción entre Dispositivos | Canal MobileConnect y Quick Cast gestual | `DeviceMessagingCard.dart` y `sensors_plus` |
| **Práctica 7** | Notificaciones Locales | Alerta nativa de descanso (120 minutos) | `flutter_local_notifications` |
| **Práctica 8** | Pruebas de Caja Negra (Black Box) | Matriz formal de 12 requisitos auditables | `PRACTICA_8_BLACK_BOX_TESTING.md` / `run-blackbox-tests.js` |
| **Práctica 9** | Bases de Datos entre Dispositivos | Persistencia multi-dispositivo en Neon Cloud | `PRACTICA_9_BD_CONECTADA_DISPOSITIVOS.md` / `.pdf` |
| **Práctica 11** | Pruebas de Caja Blanca (White Box) | Coberturas, grafos CFG, V(G) y EXPLAIN | `PRACTICA_11_WHITE_BOX_TESTING.md` / `.pdf` |
| **Práctica 12** | Optimización, Estrés y Resiliencia | Carga a 50 usuarios, índice B-Tree, OCC | `PRACTICA_12_OPTIMIZACION_ESTRES_RESILIENCIA.md` / `.pdf` |
| **Prácticas 13 y 14** | Automatización CI/CD | 13 pruebas unitarias e integración en GitHub | `PRACTICA_13_14_AUTOMATIZACION_CI_CD.md` / `.pdf` |
| **Práctica BD Cloud** | Base de Datos Documental NoSQL | Colección documental híbrida JSONB en Neon | `practica_bd_movil_firestore/` / `ReporteRepository.kt` |
| **Práctica Testing** | Pirámide de Pruebas de Software | Capas unitarias, integración y end-to-end | `practica_pyramid_testing/` / `run-pyramid-tests.js` |

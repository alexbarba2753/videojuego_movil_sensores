# Neon Tilt: Cyber Core

Videojuego móvil desarrollado en **Flutter y Dart** que integra sensores físicos del dispositivo (**Acelerómetro** y **Giroscopio**) como mecánicas centrales de control y supervivencia, además de controles táctiles/joystick virtual para pruebas en navegador.

---

## Descripción y Objetivo del Videojuego

**Neon Tilt: Cyber Core** es un videojuego arcade de laberintos dinámicos con estética neón/cyberpunk. El jugador controla un núcleo de energía que debe desplazarse por arenas con muros estáticos y móviles, láseres intermitentes, drones enemigos que patrullan y pozos de gravedad (de atracción y repulsión).

- **Objetivo principal:** Recolectar todos los **Data Cores** (orbes verdes) de la arena para desbloquear el portal de salida y cruzarlo antes de perder las **3 vidas** o que se agote el **tiempo límite**.
- **Reglas y condiciones:**
  - **Victoria:** Recoger el 100% de los Data Cores del nivel y entrar al portal verde activado.
  - **Derrota:** Perder las 3 vidas por colisionar con láseres activos o drones enemigos, o quedarse sin tiempo.
  - **Ítems especiales:** Orbes de vida extra (rojo) y bonificaciones de +10 segundos (amarillo).
- **Modos de juego:**
  - **Campaña (5 Niveles progresivos):** *Iniciación*, *Barreras Activas*, *Campo Gravitatorio*, *Sincronización EMP* y *Núcleo Central*.
  - **Modo Infinito (Endless):** Oleadas generadas proceduralmente con dificultad creciente para superar el récord máximo.
- **Puntuación y progresión:** Cada Data Core otorga puntos multiplicados por combo (hasta `x5`), bonificación por tiempo restante, desbloqueo secuencial de niveles y persistencia local del récord máximo.

---

## Sensores Utilizados y Funcionamiento

La integración de sensores se implementa con [`sensors_plus`](https://pub.dev/packages/sensors_plus) en `lib/services/sensor_service.dart`:

| Sensor / Control | Stream / Fuente | Función en el juego | Procesamiento técnico |
| --- | --- | --- | --- |
| **Acelerómetro** | `accelerometerEventStream` | Controla el movimiento y aceleración 2D del núcleo al inclinar el dispositivo. | Filtro pasa-bajos (`alpha = 0.25`), zona muerta (`0.25`), calibración de punto neutro y sensibilidad ajustable (`60%–160%`). |
| **Giroscopio** | `gyroscopeEventStream` | Dispara el **Pulso EMP** al realizar un giro rápido de muñeca. | Detecta velocidad angular `>= 4.2 rad/s` con *debounce* de `600 ms` y *cooldown* de `6 s`. Incluye respaldo por sacudida en acelerómetro. |
| **Joystick Virtual y Botón EMP** | Gestos táctiles / mouse | Control alternativo para pruebas en navegador o sin sensores. | Toma prioridad automática mientras se arrastra y regresa al acelerómetro al soltarlo. |

### Efecto del Pulso EMP
Al activar el Pulso EMP mediante el giroscopio (o el botón **EMP**), se emite una onda expansiva cian alrededor del jugador que:
1. Desactiva láseres cercanos durante `2.8 s`.
2. Aturde drones enemigos dentro del radio de impacto durante `3.2 s`.
3. Otorga `1.8 s` de escudo/invulnerabilidad temporal con vibración háptica (`HapticFeedback`).

---

## Arquitectura de la Solución

El proyecto sigue una arquitectura modular que desacopla sensores, persistencia, física 2D, estado de partida y renderizado a 60 FPS con `CustomPainter`:

```mermaid
flowchart TD
    UI[HomeScreen y GameScreen] --> GC[GameController - ChangeNotifier + Ticker 60FPS]
    SS[SensorService: Acelerómetro + Giroscopio] -->|Inclinación calibrada y pulso EMP| GC
    VJ[VirtualJoystick y Botón EMP] -->|Entrada alternativa navegador/táctil| GC
    GC --> PE[PhysicsEngine: Física 2D, colisiones y gravedad]
    GC --> LD[LevelData: 5 Niveles + Modo Infinito]
    GC --> ST[StorageService: SharedPreferences]
    GC --> PA[GameCanvas: CustomPainter]
```

### Estructura de carpetas

```text
lib/
├── main.dart                     # Punto de entrada, tema oscuro neón y bloqueo vertical (portrait)
├── models/
│   └── game_models.dart          # Entidades: PlayerBall, WallObstacle, LaserObstacle, HazardOrb, GravityZone, Collectible, Particle, GameLevel
├── services/
│   ├── sensor_service.dart       # TiltProcessor (filtro, zona muerta, calibración) y SensorService (acelerómetro + giroscopio)
│   └── storage_service.dart      # Guardado persistente de récord, niveles desbloqueados y sensibilidad
├── game/
│   ├── physics_engine.dart       # Integración de movimiento, fricción, colisiones, pozos de gravedad y Pulso EMP
│   ├── level_data.dart           # 5 niveles de campaña + generador procedural de oleadas Endless
│   └── game_controller.dart      # Bucle de actualización, combos, partículas, haptics y condiciones de victoria/derrota
├── widgets/
│   ├── game_canvas.dart          # Renderizado 60 FPS en coordenadas normalizadas (1.0 x 1.4)
│   └── virtual_joystick.dart     # Joystick virtual semi-transparente para navegador/táctil
└── screens/
    ├── home_screen.dart          # Menú principal, selector de niveles, Modo Infinito, sensibilidad y tutorial
    └── game_screen.dart          # Arena de juego, HUD, botón Calibrar, botón EMP, joystick y overlays
test/
└── physics_engine_test.dart      # Pruebas unitarias de TiltProcessor y PhysicsEngine
```

---

## Instrucciones de Instalación y Ejecución

### Requisitos previos
- **Flutter SDK** (`3.x` o superior) y **Dart SDK**.
- **Android SDK** configurado para compilar e instalar en Android.
- Dispositivo móvil físico Android con **Depuración USB** habilitada (necesario para probar acelerómetro y giroscopio reales).

### Ejecución local
```bash
# 1. Clonar el repositorio
git clone https://github.com/alexbarba2753/videojuego_movil_sensores.git
cd videojuego_movil_sensores

# 2. Instalar dependencias
flutter pub get

# 3. Ejecutar análisis estático y pruebas unitarias
flutter analyze
flutter test

# 4. Ejecutar en dispositivo móvil físico conectado
flutter run

# 5. (Opcional) Ejecutar en navegador para pruebas con joystick virtual
flutter run -d chrome
```

### Generación e instalación de la APK
```bash
flutter build apk --release
```
El archivo generado se encuentra en `build/app/outputs/flutter-apk/app-release.apk`. Para instalarlo directamente en un dispositivo conectado por USB:
```bash
adb install build/app/outputs/flutter-apk/app-release.apk
```

---

## Capturas de Pantalla

| Menú Principal | Arena de Juego (Nivel 1) | Pulso EMP y Obstáculos |
| :---: | :---: | :---: |
| *(Agregar captura: `docs/screenshots/menu.png`)* | *(Agregar captura: `docs/screenshots/gameplay.png`)* | *(Agregar captura: `docs/screenshots/emp.png`)* |

---

## Archivo APK Funcional

- **Descarga directa (APK):** *(Adjuntar `app-release.apk` en la sección Releases del repositorio o en `releases/neon_tilt_release.apk`)*

---

## Video Demostrativo

- **Video en dispositivo móvil físico evidenciando acelerómetro y giroscopio:** *(Pegar aquí el enlace al video demostrativo)*

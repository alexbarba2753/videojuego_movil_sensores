# Neon Tilt: Cyber Core

Videojuego móvil desarrollado en **Flutter y Dart** que integra sensores físicos del dispositivo (**Acelerómetro** y **Giroscopio**) como mecánicas centrales de control y combate/supervivencia.

---

## Descripción y Objetivo del Videojuego

**Neon Tilt: Cyber Core** es un juego arcade de laberintos dinámicos con estética neón/cyberpunk. El jugador controla un núcleo de energía que debe atravesar arenas llenas de muros móviles, láseres intermitentes, drones patrullando y pozos de gravedad.

- **Objetivo:** Recolectar todos los **Data Cores** (orbes verdes) de la arena para desbloquear el portal de salida y cruzarlo antes de perder las **3 vidas** o agotar el **tiempo límite**.
- **Modos de juego:**
  - **Campaña (5 Niveles progresivos):** Introduce gradualmente muros móviles, láseres sincronizados, zonas de atracción/repulsión gravitatoria y uso táctico del Pulso EMP.
  - **Modo Infinito (Endless):** Oleadas generadas proceduralmente con dificultad creciente para competir por el récord máximo.
- **Sistema de puntuación y progresión:** Puntos por cada Data Core con multiplicador de combo (hasta x5), bonificación por tiempo restante, desbloqueo progresivo de niveles y guardado persistente del récord local.

---

## Sensores Utilizados y Funcionamiento

La aplicación utiliza el paquete [`sensors_plus`](https://pub.dev/packages/sensors_plus) en `lib/services/sensor_service.dart`:

1. **Acelerómetro (`accelerometerEventStream`):**
   - **Uso:** Controla la aceleración 2D del núcleo en la arena al inclinar el teléfono.
   - **Procesamiento (`TiltProcessor`):**
     - **Filtro pasa-bajos (Low-Pass Filter):** Suaviza vibraciones naturales de la mano (`alpha = 0.25`).
     - **Zona muerta (Deadzone):** Evita desplazamientos involuntarios cuando el dispositivo está en reposo.
     - **Calibración en tiempo real:** El botón **Calibrar** fija la inclinación actual como punto neutro `(0, 0)`, permitiendo jugar cómodamente en cualquier postura.
     - **Sensibilidad ajustable:** Configurable desde el menú principal (`60%` a `160%`).

2. **Giroscopio (`gyroscopeEventStream`) + Fallback por sacudida:**
   - **Uso:** Al realizar un **giro rápido de muñeca**, se dispara el **Pulso EMP (Escudo/Onda Expansiva)**.
   - **Efecto en juego:** Desactiva temporalmente láseres cercanos, aturde drones enemigos en el radio de impacto y otorga invulnerabilidad breve (con *cooldown* de 6 segundos).
   - Si un dispositivo carece de giroscopio, el sistema incluye un respaldo automático por pico de aceleración (sacudida).

---

## Arquitectura de la Solución

La arquitectura separa la lectura de sensores, la física 2D, el estado del juego y el renderizado a 60 FPS mediante `CustomPainter`:

```text
lib/
├── main.dart                     # Punto de entrada, tema oscuro y bloqueo portrait
├── models/
│   └── game_models.dart          # Entidades: PlayerBall, WallObstacle, LaserObstacle, HazardOrb, GravityZone, Collectible, GameLevel
├── services/
│   ├── sensor_service.dart       # Acelerómetro (filtro + calibración) y Giroscopio (EMP)
│   └── storage_service.dart      # Persistencia de High Score, niveles y sensibilidad (shared_preferences)
├── game/
│   ├── physics_engine.dart       # Motor 2D: integración, fricción, colisiones, gravedad y EMP
│   ├── level_data.dart           # 5 niveles de campaña + generador procedural Endless
│   └── game_controller.dart      # Estado de partida, combos, partículas y feedback háptico
├── widgets/
│   └── game_canvas.dart          # Renderizado CustomPainter en coordenadas normalizadas
└── screens/
    ├── home_screen.dart          # Menú principal, selector de niveles, récord y tutorial
    └── game_screen.dart          # Arena de juego, HUD, calibración y overlays de Pausa/Victoria/Derrota
```

---

## Instrucciones de Instalación y Ejecución

### Requisitos previos
- Flutter SDK (`3.x` o superior) y Dart SDK.
- Dispositivo móvil físico Android con depuración USB habilitada (recomendado para probar los sensores físicos).

### Pasos para ejecutar
```bash
# 1. Instalar dependencias
flutter pub get

# 2. Verificar análisis estático y pruebas unitarias
flutter analyze
flutter test

# 3. Ejecutar en dispositivo físico conectado
flutter run

# 4. Generar APK release para instalación manual
flutter build apk --release
```
La APK generada quedará ubicada en `build/app/outputs/flutter-apk/app-release.apk`.

---

## Capturas de Pantalla y Video Demostrativo

- **Capturas de pantalla:** *(Agregar aquí las capturas tomadas desde el dispositivo físico)*
- **Video demostrativo:** *(Agregar aquí el enlace al video ejecutándose en dispositivo físico)*

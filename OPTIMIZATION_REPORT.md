# Reporte de Rendimiento y Renderizado: Módulo de Transporte y Mapas

## 1. Estado Actual (Post-Optimización del Sheet)
Los problemas críticos de **"Skipped frames"** y exceptions de layout durante el arrastre del bottom sheet han sido resueltos.
- **Antes**: Al mover el sheet, `setState` reconstruía toda la pantalla y el mapa múltiples veces por segundo.
- **Ahora**: Se usa `ValueNotifier` y `ValueListenableBuilder`. Al arrastrar, **solo** se actualiza el padding del mapa y el botón de recentrar. El resto de la UI (incluyendo el propio mapa si sus props no cambian) permanece estático.

---

## 2. Puntos Críticos de Rerender Detectados

Aunque el drag está optimizado, he identificado ineficiencias en cómo el mapa y sus marcadores manejan los datos que pueden causar "jank" (tirones) cuando lleguen actualizaciones del backend (ej. posición del conductor en tiempo real).

### A. Recreación de Marcadores en `ReusableMap` (Alto Impacto)
**Ubicación**: `lib/features/transport/presentation/widgets/reusable_map.dart`
**Problema**:
Dentro del método `build` de `ReusableMap`, se llama a `_buildMarkers()` y `_buildPolylines()` incondicionalmente.
```dart
// ReusableMap.dart
build(context) {
  return GoogleMap(
    // ...
    markers: _buildMarkers(), // <--- Se ejecuta en CADA build
    polylines: _buildPolylines(),
  );
}
```
Esto significa que cualquier actualización que cause un rebuild del widget (incluso irrelevante al mapa) forzará la regeneración de todos los objetos `Marker` de Google Maps y su envío al canal nativo.

**Recomendación**:
Implementar caché/memoización dentro de `ReusableMap`. Guardar el `Set<Marker>` en una variable de estado y solo regenerarlo en `didUpdateWidget` si las listas de entrada (`markers`, `nearbyDrivers`, `userLocation`) han cambiado realmente.

### B. Invalidación Agresiva de la Caché en `TransportHomeScreen`
**Ubicación**: `lib/features/transport/presentation/screens/transport_home_screen.dart`
**Problema**:
La función que intenta optimizar los markers (`_getCachedMarkers`) es demasiado sensible:
```dart
  List<MapMarker> _getCachedMarkers(TransportState state) {
    // Only rebuild if state reference changed
    if (_lastTransportState != state) { // <--- Invalidación global
       _lastTransportState = state;
       _cachedMarkers = _buildMarkers(state);
    }
    return _cachedMarkers;
  }
```
Si `TransportState` cambia por **cualquier razón** (ej. un loading spinner se activa, se valida un código promo, cambia un texto), `_lastTransportState != state` será `true`. Esto invalida la caché y obliga a reconstruir todos los marcadores del mapa innecesariamente.

**Recomendación**:
Refinar la condición de caché para comparar solo los campos relevantes:
```dart
if (_lastRideStatus != state.status || 
    _lastDriverLocation != state.currentRide?.driverLocation ||
    _lastNearbyDrivers != state.nearbyDrivers) {
    // Reconstruir markers
}
```

### C. Actualizaciones de `NearbyDrivers`
Al añadir `nearbyDrivers`, si estos vienen de un stream (WebSocket) con alta frecuencia, actualizarán el `transportProvider` constantemente.
- Como `TransportHomeScreen` observa todo el provider (`ref.watch(transportProvider)`), cada movimiento de un conductor cercano reconstruirá el método `build` de la pantalla.
- Gracias al `RepaintBoundary` que ya existe, el impacto visual es menor, pero el costo de lógica (Dart CPU) sigue ahí.

**Recomendación**:
Usar `select` en Riverpod para escuchar solo cambios específicos en partes críticas del árbol, o confiar en que la optimización del punto A (memoización interna del mapa) absorberá el impacto.

---

## 3. Plan de Acción Recomendado

1.  **Refactorizar `ReusableMap`**: Convertirlo en un componente inteligente que solo regenere sus `Set<Marker>` internos cuando sus propiedades cambien explícitamente.
2.  **Mejorar `_buildMarkers`**: En `TransportHomeScreen`, usar `select` para derivar los marcadores solo cuando cambie la data relevante del Ride, evitando que otros cambios de estado afecten al mapa.

¿Deseas que proceda con la implementación de la optimización (Punto 1) en `ReusableMap`?

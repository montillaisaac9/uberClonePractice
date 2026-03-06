# Análisis Completo del Proyecto YaVoy Rides

## 📱 ¿Qué es este proyecto?

**YaVoy Rides** es una aplicación Flutter para transporte y entregas (similar a Uber/Rappi). Permite a los usuarios:
- Solicitar viajes (rides)
- Agregar paradas intermedias
- Programar viajes
- Gestionar métodos de pago
- Calificar conductores
- Guardar direcciones favoritas

## 🏗️ Arquitectura del Proyecto

### Arquitectura MVVM + Clean Architecture

El proyecto utiliza una arquitectura en capas bien definida:

```
┌─────────────────────────────────────┐
│     PRESENTATION LAYER              │
│  ┌──────────┐      ┌──────────┐    │
│  │   View   │─────▶│ ViewModel│    │
│  │(Widgets) │      │(Provider)│    │
│  └──────────┘      └──────────┘    │
└─────────────────────────────────────┘
              │
              ▼
┌─────────────────────────────────────┐
│       DOMAIN LAYER                   │
│  ┌──────────────────────────────┐   │
│  │  Repository Interface         │   │
│  │  (Contrato/Abstracción)      │   │
│  └──────────────────────────────┘   │
└─────────────────────────────────────┘
              │
              ▼
┌─────────────────────────────────────┐
│        DATA LAYER                    │
│  ┌──────────┐      ┌──────────┐    │
│  │Repository│─────▶│ Services │    │
│  │  Impl    │      │(Dio/Hive)│    │
│  └──────────┘      └──────────┘    │
└─────────────────────────────────────┘
```

### Principios de Diseño

1. **Separación de responsabilidades**: Cada capa tiene un propósito específico
2. **Inversión de dependencias**: Las capas superiores dependen de abstracciones
3. **Testabilidad**: Cada componente puede testearse de forma aislada
4. **Escalabilidad**: Fácil agregar nuevas features sin afectar código existente

## 🔧 Tecnologías y Dependencias Principales

### Gestión de Estado
- **flutter_riverpod** (^2.5.1): Gestión de estado reactiva e inyección de dependencias

### Navegación
- **go_router** (^14.1.1): Sistema de navegación declarativo y type-safe

### Networking
- **dio** (^5.4.0): Cliente HTTP para peticiones API
- **socket_io_client** (^2.0.0): WebSockets para comunicación en tiempo real
- **connectivity_plus** (^5.0.2): Detección de conectividad

### Persistencia Local
- **hive** (^2.2.3) + **hive_flutter** (^1.1.0): Base de datos NoSQL local

### Maps y Ubicación
- **google_maps_flutter** (^2.5.0): Integración con Google Maps
- **geolocator** (^11.0.0): Obtención de ubicación GPS
- **geocoding** (^3.0.0): Geocodificación de direcciones

### UI/UX
- **lottie** (^3.0.0): Animaciones
- **snapping_sheet** (^3.1.0): Componentes de UI deslizables

## 📂 Estructura del Proyecto

```
lib/
├── main.dart                    # Punto de entrada
├── app.dart                     # MaterialApp.router configurado
│
├── core/                        # Código compartido/core
│   ├── config/
│   │   ├── env/
│   │   │   └── app_env.dart     # Variables de entorno (API URLs)
│   │   ├── api_config.dart      # Endpoints de la API
│   │   └── router/
│   │       └── app_router.dart  # Configuración de rutas
│   ├── network/
│   │   ├── dio_client.dart      # Cliente HTTP centralizado
│   │   ├── auth_interceptor.dart # Interceptor de autenticación
│   │   └── network_exceptions.dart # Excepciones de red
│   ├── providers/
│   │   └── core_providers.dart  # Providers globales (Dio, Hive)
│   ├── storage/
│   │   └── hive_service.dart    # Servicio de persistencia local
│   └── theme/
│       ├── app_theme.dart       # Temas claro/oscuro
│       └── theme_provider.dart  # Provider de tema
│
└── features/                    # Features de la app
    ├── auth/                    # Autenticación
    │   ├── data/                # Datos (API calls, modelos)
    │   ├── domain/              # Lógica de negocio (entidades, interfaces)
    │   └── presentation/        # UI (pantallas, widgets, providers)
    ├── transport/               # Sistema de transporte/viajes
    │   ├── data/
    │   ├── domain/
    │   └── presentation/
    ├── profile/                 # Perfil de usuario
    └── home/                    # Pantalla principal
```

## 🔄 Flujo de la Aplicación

### 1. Inicialización (main.dart)

```dart
void main() async {
  // 1. Inicializar Flutter
  WidgetsFlutterBinding.ensureInitialized();
  
  // 2. Inicializar Hive (almacenamiento local)
  await Hive.initFlutter();
  await Hive.openBox<String>(HiveBoxes.settings);
  await Hive.openBox<String>(HiveBoxes.auth);
  
  // 3. Inicializar formato de fechas (español)
  await initializeDateFormatting('es', null);
  
  // 4. Ejecutar app con ProviderScope (Riverpod)
  runApp(ProviderScope(child: MyApp()));
}
```

### 2. Flujo de Autenticación

1. **Splash Screen** (`/`):
   - Muestra mientras se rehidrata el estado de autenticación
   - Verifica si hay tokens guardados en Hive
   - Redirige según el estado:
     - Si hay sesión → `/home`
     - Si no hay sesión → `/login`

2. **Login/Register** (`/login`, `/register`):
   - Usuario ingresa credenciales
   - Se hace petición POST a `/v1/auth/login` o `/v1/auth/register`
   - Se guardan tokens y datos de usuario en Hive
   - Se actualiza el token en DioClient para futuras peticiones
   - Redirige a `/home`

3. **Home/Transport** (`/home`):
   - Pantalla principal para solicitar viajes
   - Muestra mapa con Google Maps
   - Permite seleccionar origen, destino y paradas

### 3. Flujo de Solicitud de Viaje

El flujo de transporte está dividido en múltiples pasos (steps):

1. **Confirmar Origen**: Seleccionar punto de partida
2. **Seleccionar Destino**: Elegir destino final
3. **Agregar Paradas** (opcional): Paradas intermedias
4. **Seleccionar Vehículo**: Tipo de vehículo (económico, premium, etc.)
5. **Métodos de Pago**: Elegir forma de pago
6. **Detalles de Pago**: Confirmar costo y aplicar promociones
7. **Programar Viaje** (opcional): Agendar para después
8. **Buscando Conductor**: Estado de búsqueda
9. **Conductor Asignado**: Mostrar información del conductor
10. **Viaje Activo**: Seguimiento en tiempo real
11. **Llegada al Destino**: Finalización
12. **Calificación**: Evaluar al conductor

### 4. Comunicación en Tiempo Real

- Usa **WebSockets** (socket_io_client) para:
  - Actualizaciones de ubicación del conductor
  - Cambios de estado del viaje
  - Notificaciones en tiempo real

## 🌐 Configuración de la API

### Variables de Entorno

```dart
// lib/core/config/env/app_env.dart
abstract class AppEnv {
  static const String baseUrl = 'https://api.yavoy.site';
  static const String wsUrl = 'https://api.yavoy.site/realtime';
  static const int connectTimeout = 10;
  static const int receiveTimeout = 10;
}
```

### Endpoints Principales

**Autenticación:**
- `POST /v1/auth/register` - Registro
- `POST /v1/auth/login` - Login
- `POST /v1/auth/refresh` - Refrescar tokens
- `GET /v1/auth/profile` - Obtener perfil
- `POST /v1/auth/logout` - Cerrar sesión

**Transporte:**
- `GET /v1/rides/vehicle-types` - Tipos de vehículos
- `POST /v1/rides/route` - Calcular ruta
- `POST /v1/rides` - Crear viaje
- `GET /v1/rides/current` - Viaje actual
- `POST /v1/rides/{id}/cancel` - Cancelar viaje
- `POST /v1/rides/{id}/rating` - Calificar viaje

## 🚀 Cómo Ejecutar el Proyecto

### Prerrequisitos

1. **Flutter SDK (versión 3.10.4 o superior)**
   ```bash
   flutter --version
   ```

2. **Dart SDK** (incluido con Flutter)

3. **Android Studio / VS Code** con extensiones de Flutter

4. **Dispositivo o Emulador:**
   - Android: Android Studio AVD
   - iOS: Xcode Simulator (solo macOS)
   - Web: Navegador Chrome/Edge

### Pasos para Ejecutar

#### 1. Clonar/Acceder al Proyecto

```bash
cd /home/vit/Escritorio/Orion/ya_voy/yavoyrides
```

#### 2. Instalar Dependencias

```bash
flutter pub get
```

Este comando descarga todas las dependencias definidas en `pubspec.yaml`.

#### 3. Verificar Configuración

Asegúrate de que la API esté configurada correctamente en:
- `lib/core/config/env/app_env.dart` - URLs de la API

#### 4. Ejecutar en Dispositivo/Emulador

**Android:**
```bash
flutter run
# O específicamente para Android:
flutter run -d android
```

**iOS (solo macOS):**
```bash
flutter run -d ios
```

**Web:**
```bash
flutter run -d chrome
```

**Linux:**
```bash
flutter run -d linux
```

#### 5. Ejecutar en Modo Release

```bash
flutter run --release
```

### Comandos Útiles

```bash
# Analizar código
flutter analyze

# Formatear código
flutter format .

# Limpiar build
flutter clean

# Ver dispositivos disponibles
flutter devices

# Verificar configuración
flutter doctor

# Actualizar dependencias
flutter pub upgrade

# Generar código (si hay build_runner)
flutter pub run build_runner build --delete-conflicting-outputs
```

### Configuración Adicional

#### Para Android

1. **Google Maps API Key:**
   - Obtén una API key de Google Cloud Console
   - Agrega en `android/app/src/main/AndroidManifest.xml`:
   ```xml
   <meta-data
       android:name="com.google.android.geo.API_KEY"
       android:value="TU_API_KEY_AQUI"/>
   ```

2. **Permisos:**
   - Los permisos de ubicación ya están configurados en el proyecto

#### Para iOS

1. **Google Maps API Key:**
   - Agrega en `ios/Runner/AppDelegate.swift` o `Info.plist`

2. **Permisos:**
   - Configura permisos de ubicación en `Info.plist`

## 🔐 Gestión de Estado con Riverpod

### Providers Principales

1. **authProvider**: Estado de autenticación
   ```dart
   final authState = ref.watch(authProvider);
   final isLoggedIn = authState.isAuthenticated;
   ```

2. **dioClientProvider**: Cliente HTTP
   ```dart
   final dioClient = ref.read(dioClientProvider);
   ```

3. **hiveServiceProvider**: Servicio de almacenamiento
   ```dart
   final hiveService = ref.read(hiveServiceProvider);
   ```

4. **appRouterProvider**: Router de navegación
   ```dart
   final router = ref.watch(appRouterProvider);
   ```

## 📱 Features Principales

### 1. Autenticación
- Login con email/password
- Registro de nuevos usuarios
- Persistencia de sesión (tokens en Hive)
- Refresh automático de tokens
- Logout

### 2. Transporte/Viajes
- Selección de origen y destino
- Agregar paradas intermedias
- Selección de tipo de vehículo
- Cálculo de ruta y precio
- Búsqueda de conductores
- Seguimiento en tiempo real
- Calificación de viajes
- Programación de viajes

### 3. Perfil
- Wizard de completar perfil
- Gestión de direcciones guardadas
- Métodos de pago

### 4. Mapas
- Integración con Google Maps
- Búsqueda de lugares (Google Places)
- Geocodificación inversa
- Marcadores y rutas

## 🐛 Debugging

### Logs de Debug

El proyecto tiene logging habilitado en modo debug:
- Requests HTTP se imprimen en consola
- Errores de red se muestran con detalles
- Cambios de estado de autenticación se loguean

### Ver Logs

```bash
# Android
flutter run
# Los logs aparecen en la terminal

# O usar:
adb logcat | grep flutter
```

## 📝 Notas Importantes

1. **API Backend**: La app requiere que el backend esté corriendo en `https://api.yavoy.site`

2. **Google Maps**: Necesitas configurar una API key de Google Maps para que funcionen los mapas

3. **Permisos**: La app solicita permisos de ubicación al iniciar

4. **WebSockets**: Se conecta automáticamente cuando hay un viaje activo

5. **Persistencia**: Los datos se guardan localmente en Hive, por lo que la sesión persiste entre reinicios

## 🔄 Flujo de Datos Típico

```
Usuario interactúa con UI
    ↓
View llama a ViewModel (ref.read().notifier)
    ↓
ViewModel llama a Repository
    ↓
Repository usa DioClient para petición HTTP
    ↓
Response se convierte a entidades del dominio
    ↓
ViewModel actualiza estado (StateNotifier)
    ↓
View se re-renderiza automáticamente (ref.watch)
```

## 🎯 Próximos Pasos para Desarrollo

1. **Configurar API Key de Google Maps**
2. **Verificar que el backend esté corriendo**
3. **Probar flujo de autenticación**
4. **Probar creación de viaje**
5. **Verificar permisos de ubicación**

## 📚 Documentación Adicional

- Ver `docs/TECHNICAL_DOCUMENTATION.md` para detalles técnicos completos
- Ver `README.md` para información básica del proyecto

---

**¡Listo para ejecutar!** 🚀

Si tienes problemas, verifica:
1. `flutter doctor` - Configuración de Flutter
2. `flutter pub get` - Dependencias instaladas
3. API backend corriendo
4. Permisos de ubicación configurados


# Suray Cargo - Sistema de Control de Ventas

Aplicación Flutter multiplataforma para gestión y control de ventas, cierres de caja y envíos.

## Descripción

Sistema integral de gestión comercial que permite registrar ventas, gestionar cierres de caja, buscar envíos, y mantener un historial completo de operaciones. Incluye funcionalidades de administración de usuarios, auditoría y respaldos de datos.

## Características principales

### Gestión de Ventas
- Registro completo de ventas con múltiples métodos de pago (efectivo y tarjeta)
- Generación automática de números de boleta secuenciales
- Información detallada: destinatario, remitente, destino, tipo de producto
- Validación de campos y manejo de errores
- Generación de PDF para cada venta

### Cierre de Caja
- Cierres diarios con totales por método de pago
- Generación automática de reportes PDF
- Visualización de ventas anuladas en el cierre
- Protección de datos: las ventas NO se eliminan al cerrar caja
- Histórico completo mantenido para auditoría

### Búsqueda y Consulta
- Búsqueda de envíos por número de boleta, destinatario o remitente
- Visualización en tiempo real de envíos del día actual
- Filtros avanzados por destino, método de pago y fechas
- Vista detallada de cada venta

### Histórico de Cierres
- Calendario interactivo en español (lunes a domingo)
- Consulta de cierres hasta 3 meses atrás
- Vista por día, semana o mes
- Estadísticas diarias: número de ventas, totales por método de pago
- Detalle completo de ventas por fecha seleccionada

### Gestión de Operaciones
- Reimpresión de boletas anteriores
- Anulación de ventas con registro de motivo
- Historial de anulaciones visible en cierres de caja
- Sistema seguro: eliminación de datos bloqueada en producción

### Administración (Solo Administradores)
- Gestión de usuarios del sistema
- Panel de auditoría con acceso a todas las operaciones
- Sistema de respaldos automáticos y manuales
- Control de permisos por rol

## Requisitos previos

### Software
- Flutter SDK 3.8.1 o superior
- Dart SDK compatible
- Android Studio, VS Code o IntelliJ IDEA
- Git para control de versiones

### Plataformas soportadas
- Linux (desarrollo y despliegue)
- Android 6.0 o superior (API 23+)
- iOS 12.0 o superior (requiere Xcode en macOS)
- Windows (escritorio)
- macOS (escritorio)
- Web

## Instalación

### 1. Clonar el repositorio

```bash
git clone <url-del-repositorio>
cd cargoControlSuray
```

### 2. Instalar dependencias

```bash
flutter pub get
```

### 3. Verificar instalación

```bash
flutter doctor
```

## Ejecutar la aplicación

### Modo desarrollo

```bash
# Listar dispositivos disponibles
flutter devices

# Ejecutar en dispositivo específico
flutter run -d <device-id>

# Ejecutar en modo debug
flutter run --debug

# Ejecutar con hot reload
flutter run
```

### Compilar para producción

```bash
# Android APK
flutter build apk --release

# Android App Bundle (Google Play)
flutter build appbundle --release

# Linux
flutter build linux --release

# Windows
flutter build windows --release

# Web
flutter build web --release
```

## Estructura del proyecto

```
lib/
├── main.dart                      # Punto de entrada y navegación principal
├── models/
│   └── venta.dart                 # Modelo de datos de ventas
├── pages/
│   ├── login_page.dart            # Pantalla de inicio de sesión
│   ├── venta_page.dart            # Registro de ventas
│   ├── cierre_caja_page.dart      # Cierre de caja diario
│   ├── buscar_envio_page.dart     # Búsqueda de envíos
│   ├── reimprimir_page.dart       # Reimpresión de boletas
│   ├── anular_venta_page.dart     # Anulación de ventas
│   ├── historico_cierres_page.dart # Histórico con calendario
│   ├── auditoria_page.dart        # Panel de auditoría (admin)
│   ├── usuarios_page.dart         # Gestión de usuarios (admin)
│   └── respaldos_page.dart        # Respaldos del sistema (admin)
└── services/
    ├── ventas_service.dart        # Lógica de negocio de ventas
    ├── usuarios_service.dart      # Gestión de usuarios
    ├── pdf_service.dart           # Generación de PDFs
    └── respaldo_service.dart      # Sistema de respaldos

android/                           # Configuración Android
ios/                              # Configuración iOS
linux/                            # Configuración Linux
windows/                          # Configuración Windows
macos/                            # Configuración macOS
web/                              # Configuración Web
```

## Uso del sistema

### Primer inicio

1. Iniciar la aplicación
2. Ingresar con credenciales de administrador por defecto
3. Crear usuarios adicionales desde el panel de administración
4. Configurar permisos según roles

### Flujo de trabajo diario

1. Iniciar sesión con usuario asignado
2. Registrar ventas del día desde "Registro de Ventas"
3. Buscar envíos existentes cuando sea necesario
4. Reimprimir boletas si el cliente lo solicita
5. Anular ventas con motivo justificado si es requerido
6. Al final del día, realizar "Cierre de Caja"
7. Verificar reporte PDF generado

### Consultas posteriores

- Usar "Histórico de Cierres" para revisar días anteriores
- Navegar por el calendario para ver estadísticas por fecha
- Consultar detalle completo de ventas por día

## Configuración

### Idioma y localización

La aplicación está configurada para español de Chile (es_CL):
- Formato de moneda: Peso chileno
- Formato de fecha: DD/MM/YYYY
- Calendario: Lunes a Domingo

Para cambiar la localización, modificar en `lib/main.dart`:

```dart
supportedLocales: const [
  Locale('es', 'CL'),  // Modificar según país
  Locale('es', ''),
],
```

### Almacenamiento de datos

El sistema utiliza SharedPreferences para almacenamiento local:
- Datos de usuarios
- Ventas y cierres
- Configuraciones del sistema

Ubicación de datos según plataforma:
- Android: `/data/data/com.example.app/shared_prefs/`
- Linux: `~/.local/share/`
- Windows: `%APPDATA%\`

## Seguridad

### Protección de datos en producción

El sistema tiene bloqueadas las siguientes funciones peligrosas:
- Eliminación directa de ventas
- Limpieza masiva de datos
- Las ventas se mantienen incluso después del cierre de caja

Para operaciones especiales, usar las funciones seguras:
- Anular ventas (mantiene registro completo)
- Sistema de respaldos para recuperación
- Auditoría completa de operaciones

### Roles y permisos

#### Usuario Normal
- Registro de ventas
- Cierre de caja (solo sus ventas)
- Búsqueda de envíos
- Reimprimir boletas
- Anular ventas propias
- Ver histórico de cierres

#### Administrador
- Todas las funciones de usuario normal
- Gestión de usuarios
- Auditoría completa del sistema
- Respaldos y restauración
- Ver ventas de todos los usuarios
- Cierres de caja globales

## Dependencias principales

```yaml
dependencies:
  flutter_localizations: SDK
  shared_preferences: ^2.2.2    # Almacenamiento local
  path_provider: ^2.1.2         # Acceso a directorios
  intl: ^0.20.2                 # Formato de fechas y moneda
  table_calendar: ^3.1.2        # Calendario interactivo
  http: ^1.2.0                  # Peticiones HTTP
```

## Solución de problemas

### Error: Datos no se guardan
- Verificar permisos de escritura en el dispositivo
- Comprobar espacio disponible en almacenamiento
- Revisar logs de la aplicación

### Error: PDF no se genera
- Verificar permisos de almacenamiento
- Comprobar que path_provider tenga acceso
- Revisar directorio de descarga en el dispositivo

### Usuario no puede iniciar sesión
- Verificar credenciales
- Comprobar que el usuario esté activo
- Revisar que SharedPreferences esté funcionando

### Histórico no muestra datos
- Verificar que existan ventas en los últimos 3 meses
- Comprobar filtros de fecha aplicados
- Revisar que las ventas no estén todas anuladas

## Mantenimiento

### Respaldos

El sistema genera respaldos automáticos periódicos. Para respaldo manual:
1. Acceder como administrador
2. Ir a "Respaldos"
3. Seleccionar "Crear Respaldo"
4. El archivo JSON se guardará en el almacenamiento del dispositivo

### Restauración

1. Acceder como administrador
2. Ir a "Respaldos"
3. Seleccionar archivo de respaldo
4. Confirmar restauración
5. Reiniciar aplicación

## Desarrollo

### Ejecutar tests

```bash
flutter test
```

### Análisis de código

```bash
flutter analyze
```

### Formatear código

```bash
flutter format lib/
```

### Generar documentación

```bash
dart doc .
```

## Contribución

1. Fork del repositorio
2. Crear rama para feature (`git checkout -b feature/nueva-funcionalidad`)
3. Commit de cambios (`git commit -am 'Agregar nueva funcionalidad'`)
4. Push a la rama (`git push origin feature/nueva-funcionalidad`)
5. Crear Pull Request

## Licencia

Este proyecto está desarrollado para uso interno de Suray Cargo.

## Soporte

Para problemas técnicos o consultas:
- Revisar la documentación en este README
- Consultar los logs de la aplicación
- Contactar al equipo de desarrollo

---

Desarrollado para Suray Cargo
Sistema de Control de Ventas v1.0.0

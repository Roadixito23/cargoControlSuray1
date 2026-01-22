# Cargo Control Suray

Aplicación Flutter para procesar pagos con SumUp en Android.

## 🚀 Características

- ✅ Integración completa con SumUp SDK
- ✅ Procesamiento de pagos con terminal SumUp
- ✅ Soporte para Android 6.0+ (API 23)
- ✅ Gestión de permisos Bluetooth y ubicación
- ✅ Interfaz intuitiva y fácil de usar

## 📋 Requisitos previos

### 1. Cuenta de SumUp
- Regístrate en [SumUp Developers](https://me.sumup.com/developers)
- Crea una aplicación en el panel de desarrolladores
- Obtén tu **Affiliate Key** (API Key)

### 2. Hardware
- Terminal SumUp (Air, Air Lite o PIN+)
- Dispositivo Android 6.0 o superior
- Bluetooth activado

### 3. Software
- Flutter SDK 3.8.1+
- Android Studio o VS Code
- Dispositivo Android conectado por USB

## 🔧 Configuración

### Paso 1: Configurar Affiliate Key

Edita el archivo [lib/main.dart](lib/main.dart) y reemplaza `TU_AFFILIATE_KEY_AQUI` con tu Affiliate Key real:

```dart
final String _sumupAffiliateKey = 'tu_affiliate_key_real_aqui';
```

### Paso 2: Configurar moneda

Cambia la moneda según tu país (línea ~40 en [lib/main.dart](lib/main.dart)):

```dart
final String _currency = 'EUR'; // EUR, USD, MXN, COP, etc.
```

Códigos de moneda soportados:
- `EUR` - Euro
- `USD` - Dólar estadounidense
- `GBP` - Libra esterlina
- `MXN` - Peso mexicano
- `BRL` - Real brasileño
- `COP` - Peso colombiano
- Y más...

### Paso 3: Instalar dependencias

```bash
flutter pub get
```

## 🏃 Ejecutar la aplicación

### Con dispositivo conectado por USB:

1. Habilita la depuración USB en tu dispositivo Android
2. Conecta el dispositivo por USB
3. Ejecuta:

```bash
flutter devices  # Verifica que se detecte el dispositivo
flutter run
```

### Con emulador Android:

```bash
flutter emulators  # Lista emuladores disponibles
flutter emulators --launch <emulator_id>
flutter run
```

## 📱 Uso de la aplicación

### Primera vez:

1. **Iniciar sesión**: Al abrir la app, presiona "Iniciar Sesión"
   - Se abrirá la app de SumUp
   - Ingresa tus credenciales de SumUp
   - Autoriza la aplicación

2. **Emparejar terminal**: 
   - Presiona "Preparar Terminal"
   - Sigue las instrucciones para conectar tu terminal SumUp vía Bluetooth

3. **Procesar pago**:
   - Presiona "Procesar Pago"
   - Ingresa el monto a cobrar
   - Sigue las instrucciones en el terminal
   - El cliente pasa/inserta la tarjeta
   - ¡Pago completado!

## 📦 Estructura del proyecto

```
lib/
  ├── main.dart           # Interfaz principal de la app
  └── sumup_service.dart  # Servicio de integración con SumUp

android/
  └── app/
      ├── build.gradle.kts         # Configuración de compilación
      └── src/main/AndroidManifest.xml  # Permisos y configuración
```

## 🔐 Permisos requeridos

La app solicita los siguientes permisos (configurados en AndroidManifest.xml):

- `INTERNET` - Comunicación con API de SumUp
- `BLUETOOTH` / `BLUETOOTH_ADMIN` - Conexión con terminal
- `BLUETOOTH_CONNECT` / `BLUETOOTH_SCAN` - Android 12+
- `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` - Requerido para Bluetooth

## 🐛 Solución de problemas

### Error: "SumUp no está inicializado"
- Verifica que hayas configurado correctamente tu Affiliate Key
- Asegúrate de que no sea `TU_AFFILIATE_KEY_AQUI`

### Error: "Login cancelado"
- Verifica que tengas la app de SumUp instalada
- Instala desde: [Google Play Store](https://play.google.com/store/apps/details?id=com.sumup.merchant)

### Terminal no se conecta
- Activa Bluetooth en tu dispositivo
- Asegúrate de que el terminal esté encendido y cerca
- Ve a Configuración (icono de ajustes) para emparejar manualmente

### Permisos denegados
- Ve a Configuración de Android > Apps > Cargo Control Suray > Permisos
- Activa todos los permisos necesarios

## 📚 Documentación adicional

- [SumUp SDK Documentation](https://developer.sumup.com/)
- [Flutter Documentation](https://flutter.dev/docs)
- [Package sumup](https://pub.dev/packages/sumup)

## 🔄 Actualizar dependencias

```bash
flutter pub upgrade
```

## 🏗️ Compilar para producción

```bash
# APK
flutter build apk --release

# App Bundle (recomendado para Google Play)
flutter build appbundle --release
```

## 📝 Notas importantes

1. **Modo prueba vs producción**: SumUp maneja automáticamente el entorno según la configuración de tu cuenta
2. **Certificado de firma**: Para publicar en Google Play, necesitas configurar la firma de la app
3. **Comisiones**: Revisa las comisiones de SumUp en tu país
4. **Soporte**: Contacta a soporte de SumUp para problemas con la API o terminales

## 📄 Licencia

Este proyecto es un ejemplo de integración. Revisa los términos de uso de SumUp antes de usar en producción.

---

Desarrollado con ❤️ para Suray

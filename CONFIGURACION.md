# 📝 Información Necesaria para SumUp Integration

## 🔑 Credenciales SumUp

Para que la aplicación funcione correctamente, necesitas proporcionar:

### 1. **Affiliate Key (REQUERIDO)**

**¿Qué es?**
Es la clave de autenticación que te proporciona SumUp para usar su SDK en tu aplicación.

**¿Cómo obtenerla?**

1. Ve a: https://me.sumup.com/developers
2. Inicia sesión con tu cuenta de comerciante SumUp
3. Crea una nueva aplicación
4. Copia tu **Affiliate Key** (también llamado API Key)

**¿Dónde configurarla?**
En el archivo `lib/main.dart`, línea ~40:

```dart
final String _sumupAffiliateKey = 'PEGA_TU_AFFILIATE_KEY_AQUI';
```

**⚠️ IMPORTANTE:** Reemplaza `'TU_AFFILIATE_KEY_AQUI'` con tu clave real.

---

### 2. **Moneda del comercio (REQUERIDO)**

**¿Qué es?**
El código ISO de la moneda en la que procesarás los pagos.

**¿Dónde configurarla?**
En el archivo `lib/main.dart`, línea ~43:

```dart
final String _currency = 'EUR'; // Cambia según tu país
```

**Códigos de moneda comunes:**
- **España:** `'EUR'`
- **México:** `'MXN'`
- **Colombia:** `'COP'`
- **Argentina:** `'ARS'`
- **Estados Unidos:** `'USD'`
- **Chile:** `'CLP'`
- **Perú:** `'PEN'`

---

## 📱 Hardware Necesario

### Terminal SumUp

Necesitas uno de estos dispositivos:
- ✅ **SumUp Air** (Recomendado)
- ✅ **SumUp Air Lite**
- ✅ **SumUp Solo**
- ✅ **SumUp PIN+**
- ✅ **SumUp 3G**

**¿Dónde conseguirlo?**
- Tienda oficial: https://store.sumup.com/
- Puedes usar link de afiliado para apoyar el proyecto: [Ver README.md](../README.md)

---

## 🔧 Configuración del Dispositivo Android

### Requisitos:
- Android 6.0 (API 23) o superior ✅ (Ya configurado)
- Bluetooth activado
- Depuración USB activada
- Ubicación GPS activada (requerido para Bluetooth)

### Activar Depuración USB:

1. Ve a **Ajustes > Acerca del teléfono**
2. Toca **Número de compilación** 7 veces
3. Vuelve a **Ajustes > Opciones de desarrollador**
4. Activa **Depuración USB**
5. Conecta el dispositivo por USB
6. Acepta el mensaje "¿Permitir depuración USB?"

---

## 📦 Instalación de la App SumUp

**IMPORTANTE:** Debes instalar la app oficial de SumUp en tu dispositivo Android:

- **Google Play:** https://play.google.com/store/apps/details?id=com.sumup.merchant

La app de SumUp es necesaria para:
1. El proceso de login
2. Emparejar el terminal por primera vez
3. Gestionar la configuración del terminal

---

## 🚀 Pasos para Ejecutar

### 1. Verificar dispositivo conectado

```bash
flutter devices
```

Deberías ver tu dispositivo Android listado.

### 2. Ejecutar la aplicación

```bash
flutter run
```

O en VS Code: presiona `F5` o `Cmd/Ctrl+Shift+D` > Run

---

## 📝 Flujo de Primera Configuración

Una vez que la app esté instalada en tu dispositivo:

### Paso 1: Configurar Affiliate Key
- Edita `lib/main.dart` con tu clave real
- Reinicia la app

### Paso 2: Iniciar Sesión
1. Abre la app
2. Presiona "Iniciar Sesión"
3. Se abrirá la app de SumUp
4. Ingresa tus credenciales de comerciante
5. Autoriza la aplicación

### Paso 3: Emparejar Terminal
1. Enciende tu terminal SumUp
2. En la app, presiona el icono de configuración (⚙️)
3. Sigue las instrucciones para emparejar vía Bluetooth
4. O presiona "Preparar Terminal" en la app

### Paso 4: Procesar un Pago
1. Presiona "Procesar Pago"
2. Ingresa el monto
3. Presiona "Continuar"
4. Sigue las instrucciones en el terminal
5. El cliente pasa/inserta su tarjeta
6. ¡Listo! Pago procesado

---

## 🔍 Solución de Problemas

### "SumUp no está inicializado"
→ Verifica que tu Affiliate Key sea válida

### "Login cancelado"
→ Asegúrate de tener instalada la app de SumUp desde Google Play

### "Terminal no se conecta"
→ Verifica:
- Bluetooth activado
- GPS/Ubicación activada
- Terminal encendido y cerca
- Batería del terminal suficiente

### "Permission denied"
→ Ve a Ajustes > Apps > Cargo Control Suray > Permisos
→ Activa todos los permisos (Bluetooth, Ubicación)

---

## 📚 Recursos Adicionales

- **Documentación SumUp:** https://developer.sumup.com/
- **Dashboard de Desarrolladores:** https://me.sumup.com/developers
- **Soporte SumUp:** https://sumup.com/es-es/ayuda/

---

## 💡 Siguiente Paso

**Edita ahora `lib/main.dart`** con tu Affiliate Key y moneda, luego ejecuta:

```bash
flutter run
```

¡Y estarás listo para procesar pagos! 🎉

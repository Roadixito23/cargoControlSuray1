#!/bin/bash

echo "🔧 Configurando Android SDK para Flutter..."

# Configurar variables de entorno
export ANDROID_HOME=$HOME/Android/Sdk
export PATH=$PATH:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools

# Configurar Flutter para usar el Android SDK
flutter config --android-sdk $ANDROID_HOME

echo ""
echo "📋 Verificando instalación..."
flutter doctor -v

echo ""
echo "✅ Configuración completada!"
echo ""
echo "📱 Próximos pasos:"
echo "1. Abre Android Studio con: /opt/android-studio/bin/studio.sh"
echo "2. Completa el asistente de configuración inicial"
echo "3. Instala el Android SDK (API 34 recomendado)"
echo "4. Crea un emulador Android o conecta un dispositivo por USB"
echo "5. Ejecuta: flutter devices"
echo "6. Ejecuta: flutter run"
echo ""
echo "📖 Documentación: https://flutter.dev/docs/get-started/install/linux#android-setup"

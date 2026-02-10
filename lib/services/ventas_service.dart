import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/venta.dart';

class VentasService {
  static const String _ventasKey = 'ventas_guardadas';
  static const String _contadorBoletaKey = 'contador_boleta';

  // Obtener el siguiente número de boleta
  Future<String> obtenerSiguienteNumeroBoleta() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final contador = prefs.getInt(_contadorBoletaKey) ?? 0;
      final nuevoContador = contador + 1;
      await prefs.setInt(_contadorBoletaKey, nuevoContador);

      // Formatear a 6 dígitos (000001)
      return nuevoContador.toString().padLeft(6, '0');
    } catch (e) {
      print('Error al obtener número de boleta: $e');
      return '000000';
    }
  }

  // Guardar una venta
  Future<bool> guardarVenta(Venta venta) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ventas = await obtenerVentas();

      ventas.add(venta);

      // Convertir a JSON y guardar
      final ventasJson = ventas.map((v) => v.toJson()).toList();
      final ventasString = jsonEncode(ventasJson);

      await prefs.setString(_ventasKey, ventasString);

      return true;
    } catch (e) {
      print('Error al guardar venta: $e');
      return false;
    }
  }

  // Obtener todas las ventas
  Future<List<Venta>> obtenerVentas() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ventasString = prefs.getString(_ventasKey);

      if (ventasString == null || ventasString.isEmpty) {
        return [];
      }

      final List<dynamic> ventasJson = jsonDecode(ventasString);
      return ventasJson.map((json) => Venta.fromJson(json)).toList();
    } catch (e) {
      print('Error al obtener ventas: $e');
      return [];
    }
  }

  // Obtener ventas de hoy
  Future<List<Venta>> obtenerVentasHoy() async {
    final todasVentas = await obtenerVentas();
    final hoy = DateTime.now();

    return todasVentas.where((venta) {
      return venta.fecha.year == hoy.year &&
          venta.fecha.month == hoy.month &&
          venta.fecha.day == hoy.day;
    }).toList();
  }

  // Calcular total de ventas
  Future<double> calcularTotalVentas() async {
    final ventas = await obtenerVentas();
    return ventas.fold<double>(0.0, (sum, venta) => sum + venta.monto);
  }

  // Calcular total de ventas de hoy
  Future<double> calcularTotalVentasHoy() async {
    final ventas = await obtenerVentasHoy();
    return ventas.fold<double>(0.0, (sum, venta) => sum + venta.monto);
  }

  // Calcular total por método de pago
  Future<Map<String, double>> calcularTotalPorMetodo() async {
    final ventas = await obtenerVentas();
    double efectivo = 0.0;
    double tarjeta = 0.0;

    for (var venta in ventas) {
      if (venta.metodoPago == 'efectivo') {
        efectivo += venta.monto;
      } else {
        tarjeta += venta.monto;
      }
    }

    return {'efectivo': efectivo, 'tarjeta': tarjeta};
  }

  // FUNCIÓN DESHABILITADA POR SEGURIDAD EN PRODUCCIÓN
  // La eliminación directa de ventas ha sido deshabilitada para proteger los datos
  // Usa la función anularVenta() en su lugar para mantener el historial
  Future<bool> eliminarVenta(String ventaId) async {
    print('ADVERTENCIA: Intento de eliminar venta bloqueado por seguridad');
    print('Usa anularVenta() en su lugar para mantener el historial');
    return false; // Siempre retorna false para bloquear la eliminación

    /* CÓDIGO ORIGINAL COMENTADO POR SEGURIDAD
    try {
      final prefs = await SharedPreferences.getInstance();
      final ventas = await obtenerVentas();

      ventas.removeWhere((venta) => venta.id == ventaId);

      final ventasJson = ventas.map((v) => v.toJson()).toList();
      final ventasString = jsonEncode(ventasJson);

      await prefs.setString(_ventasKey, ventasString);

      return true;
    } catch (e) {
      print('Error al eliminar venta: $e');
      return false;
    }
    */
  }

  // FUNCIÓN DESHABILITADA POR SEGURIDAD EN PRODUCCIÓN
  // Esta función es extremadamente peligrosa y ha sido deshabilitada permanentemente
  // NO USAR EN PRODUCCIÓN - Elimina TODAS las ventas sin posibilidad de recuperación
  Future<bool> limpiarVentas() async {
    print('ADVERTENCIA CRÍTICA: Intento de limpiar todas las ventas BLOQUEADO');
    print(
      'Esta acción eliminaría TODOS los datos de ventas de forma permanente',
    );
    return false; // Siempre retorna false para bloquear

    /* CÓDIGO ORIGINAL BLOQUEADO POR SEGURIDAD - NO DESCOMENTAR
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_ventasKey);
      return true;
    } catch (e) {
      print('Error al limpiar ventas: $e');
      return false;
    }
    */
  }

  // Limpiar solo las ventas del día actual
  Future<bool> limpiarVentasHoy() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todasVentas = await obtenerVentas();
      final hoy = DateTime.now();

      // Filtrar para mantener solo las ventas que NO son de hoy
      final ventasAMantener = todasVentas.where((venta) {
        return !(venta.fecha.year == hoy.year &&
            venta.fecha.month == hoy.month &&
            venta.fecha.day == hoy.day);
      }).toList();

      // Guardar las ventas filtradas
      final ventasJson = ventasAMantener.map((v) => v.toJson()).toList();
      final ventasString = jsonEncode(ventasJson);
      await prefs.setString(_ventasKey, ventasString);

      return true;
    } catch (e) {
      print('Error al limpiar ventas del día: $e');
      return false;
    }
  }

  // Obtener ventas por usuario
  Future<List<Venta>> obtenerVentasPorUsuario(String usuarioId) async {
    final todasVentas = await obtenerVentas();
    return todasVentas.where((venta) => venta.usuarioId == usuarioId).toList();
  }

  // Obtener ventas de hoy por usuario
  Future<List<Venta>> obtenerVentasHoyPorUsuario(String usuarioId) async {
    final ventasHoy = await obtenerVentasHoy();
    return ventasHoy.where((venta) => venta.usuarioId == usuarioId).toList();
  }

  // Calcular total de ventas por usuario
  Future<double> calcularTotalVentasPorUsuario(String usuarioId) async {
    final ventas = await obtenerVentasPorUsuario(usuarioId);
    return ventas.fold<double>(0.0, (sum, venta) => sum + venta.monto);
  }

  // Calcular total de ventas de hoy por usuario
  Future<double> calcularTotalVentasHoyPorUsuario(String usuarioId) async {
    final ventas = await obtenerVentasHoyPorUsuario(usuarioId);
    return ventas.fold<double>(0.0, (sum, venta) => sum + venta.monto);
  }

  // Calcular total por método de pago por usuario
  Future<Map<String, double>> calcularTotalPorMetodoPorUsuario(
    String usuarioId,
  ) async {
    final ventas = await obtenerVentasPorUsuario(usuarioId);
    double efectivo = 0.0;
    double tarjeta = 0.0;

    for (var venta in ventas) {
      if (venta.metodoPago == 'efectivo') {
        efectivo += venta.monto;
      } else {
        tarjeta += venta.monto;
      }
    }

    return {'efectivo': efectivo, 'tarjeta': tarjeta};
  }

  // Obtener todos los usuarios que han realizado ventas
  Future<Set<String>> obtenerUsuariosConVentas() async {
    final ventas = await obtenerVentas();
    return ventas.map((venta) => venta.usuarioId).toSet();
  }

  // Exportar todas las ventas a JSON string (para respaldo)
  Future<String> exportarVentasAJson() async {
    final ventas = await obtenerVentas();
    final ventasJson = ventas.map((v) => v.toJson()).toList();
    return jsonEncode(ventasJson);
  }

  // Importar ventas desde JSON string (para restaurar respaldo)
  Future<bool> importarVentasDesdeJson(String jsonString) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<dynamic> ventasJson = jsonDecode(jsonString);

      // Validar que sea un array válido parseando cada elemento
      for (var json in ventasJson) {
        Venta.fromJson(json); // Validar estructura
      }

      // Guardar las ventas
      final ventasString = jsonEncode(ventasJson);
      await prefs.setString(_ventasKey, ventasString);

      return true;
    } catch (e) {
      print('Error al importar ventas: $e');
      return false;
    }
  }

  // Anular una venta
  Future<bool> anularVenta(
    String ventaId,
    String motivo,
    String usuarioNombre,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ventas = await obtenerVentas();

      // Buscar la venta
      final indice = ventas.indexWhere((venta) => venta.id == ventaId);
      if (indice == -1) {
        print('Venta no encontrada');
        return false;
      }

      final ventaOriginal = ventas[indice];

      // Si ya está anulada, no hacer nada
      if (ventaOriginal.anulada) {
        print('La venta ya está anulada');
        return false;
      }

      // Crear una nueva venta anulada
      final ventaAnulada = Venta(
        id: ventaOriginal.id,
        numeroBoleta: ventaOriginal.numeroBoleta,
        monto: ventaOriginal.monto,
        metodoPago: ventaOriginal.metodoPago,
        fecha: ventaOriginal.fecha,
        descripcion: ventaOriginal.descripcion,
        destino: ventaOriginal.destino,
        item: ventaOriginal.item,
        cantidad: ventaOriginal.cantidad,
        tipoProducto: ventaOriginal.tipoProducto,
        destinatario: ventaOriginal.destinatario,
        remitente: ventaOriginal.remitente,
        usuarioId: ventaOriginal.usuarioId,
        usuarioNombre: ventaOriginal.usuarioNombre,
        numeroOperacion: ventaOriginal.numeroOperacion,
        anulada: true,
        motivoAnulacion: motivo,
        fechaAnulacion: DateTime.now(),
        usuarioAnulacion: usuarioNombre,
      );

      // Reemplazar la venta original con la anulada
      ventas[indice] = ventaAnulada;

      // Guardar
      final ventasJson = ventas.map((v) => v.toJson()).toList();
      final ventasString = jsonEncode(ventasJson);
      await prefs.setString(_ventasKey, ventasString);

      return true;
    } catch (e) {
      print('Error al anular venta: $e');
      return false;
    }
  }

  // Obtener ventas anuladas de hoy
  Future<List<Venta>> obtenerVentasAnuladasHoy() async {
    final ventasHoy = await obtenerVentasHoy();
    return ventasHoy.where((venta) => venta.anulada).toList();
  }

  // Obtener ventas anuladas de hoy por usuario
  Future<List<Venta>> obtenerVentasAnuladasHoyPorUsuario(
    String usuarioId,
  ) async {
    final ventasHoy = await obtenerVentasHoyPorUsuario(usuarioId);
    return ventasHoy.where((venta) => venta.anulada).toList();
  }

  // Calcular total de ventas excluyendo anuladas
  Future<double> calcularTotalVentasActivas() async {
    final ventas = await obtenerVentas();
    final ventasActivas = ventas.where((v) => !v.anulada).toList();
    return ventasActivas.fold<double>(0.0, (sum, venta) => sum + venta.monto);
  }

  // Calcular total de ventas de hoy excluyendo anuladas
  Future<double> calcularTotalVentasActivasHoy() async {
    final ventas = await obtenerVentasHoy();
    final ventasActivas = ventas.where((v) => !v.anulada).toList();
    return ventasActivas.fold<double>(0.0, (sum, venta) => sum + venta.monto);
  }
}

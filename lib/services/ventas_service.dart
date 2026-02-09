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

  // Eliminar una venta
  Future<bool> eliminarVenta(String ventaId) async {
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
  }

  // Limpiar todas las ventas (usar con precaución)
  Future<bool> limpiarVentas() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_ventasKey);
      return true;
    } catch (e) {
      print('Error al limpiar ventas: $e');
      return false;
    }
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
      String usuarioId) async {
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
}

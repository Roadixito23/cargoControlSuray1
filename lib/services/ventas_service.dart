import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/venta.dart';

class VentasService {
  static const String _ventasKey = 'ventas_guardadas';
  static const String _apiKey = 'sup_sk_KVFhHNMarvjSuBNjGyg3ftjA3IaeuQXqq';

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
    return ventas.fold(0.0, (sum, venta) => sum + venta.monto);
  }

  // Calcular total de ventas de hoy
  Future<double> calcularTotalVentasHoy() async {
    final ventas = await obtenerVentasHoy();
    return ventas.fold(0.0, (sum, venta) => sum + venta.monto);
  }

  // Calcular total por método de pago
  Future<Map<String, double>> calcularTotalPorMetodo() async {
    final ventas = await obtenerVentas();
    double efectivo = 0.0;
    double datafono = 0.0;
    
    for (var venta in ventas) {
      if (venta.metodoPago == 'efectivo') {
        efectivo += venta.monto;
      } else {
        datafono += venta.monto;
      }
    }
    
    return {
      'efectivo': efectivo,
      'datafono': datafono,
    };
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

  // API Key para integración futura con backend
  String get apiKey => _apiKey;
}

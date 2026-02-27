import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/venta.dart';
import 'auditoria_service.dart';

class VentasService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _colVentas = 'ventas';
  static const String _colCounters = 'counters';

  // ── Helpers de conversión Firestore ──────────────────────────────────────────

  /// Convierte un Venta a un mapa para Firestore (DateTime → Timestamp).
  Map<String, dynamic> _toFirestore(Venta venta) {
    final map = venta.toJson();
    map['fecha'] = Timestamp.fromDate(venta.fecha);
    if (venta.fechaAnulacion != null) {
      map['fechaAnulacion'] = Timestamp.fromDate(venta.fechaAnulacion!);
    } else {
      map['fechaAnulacion'] = null;
    }
    return map;
  }

  /// Convierte un documento de Firestore a Venta (Timestamp → DateTime).
  Venta _fromFirestore(Map<String, dynamic> data) {
    final map = Map<String, dynamic>.from(data);
    if (map['fecha'] is Timestamp) {
      map['fecha'] = (map['fecha'] as Timestamp).toDate().toIso8601String();
    }
    if (map['fechaAnulacion'] is Timestamp) {
      map['fechaAnulacion'] =
          (map['fechaAnulacion'] as Timestamp).toDate().toIso8601String();
    }
    return Venta.fromJson(map);
  }

  /// Clave del documento de contador según la sucursal.
  String _counterDocId(String sucursal) =>
      sucursal == 'aysen' ? 'boleta_aysen' : 'boleta_coyhaique';

  /// Prefijo de boleta según la sucursal.
  String _prefijo(String sucursal) => sucursal == 'aysen' ? 'AYS' : 'COY';

  // ── Contadores de boleta ──────────────────────────────────────────────────────

  /// Solo lee el próximo número sin incrementar el contador (para previsualización).
  Future<String> peekSiguienteNumeroBoleta([String sucursal = 'coyhaique']) async {
    try {
      final docRef = _db.collection(_colCounters).doc(_counterDocId(sucursal));
      final snap = await docRef.get();
      final contador = snap.exists ? (snap.data()?['contador'] as int? ?? 0) : 0;
      return '${_prefijo(sucursal)}-${(contador + 1).toString().padLeft(6, '0')}';
    } catch (e) {
      return '???-000000';
    }
  }

  /// Incrementa el contador y retorna el número (usar solo al registrar una venta).
  Future<String> obtenerSiguienteNumeroBoleta([String sucursal = 'coyhaique']) async {
    try {
      final docRef = _db.collection(_colCounters).doc(_counterDocId(sucursal));
      final prefijo = _prefijo(sucursal);

      final numeroBoleta = await _db.runTransaction<String>((transaction) async {
        final snap = await transaction.get(docRef);
        final currentCount =
            snap.exists ? (snap.data()?['contador'] as int? ?? 0) : 0;
        final newCount = currentCount + 1;
        transaction.set(
          docRef,
          {'contador': newCount},
          SetOptions(merge: true),
        );
        return '$prefijo-${newCount.toString().padLeft(6, '0')}';
      });

      return numeroBoleta;
    } catch (e) {
      print('Error al obtener número de boleta: $e');
      return '???-000000';
    }
  }

  // ── Operaciones CRUD de ventas ────────────────────────────────────────────────

  // Guardar una venta
  Future<bool> guardarVenta(Venta venta) async {
    try {
      await _db
          .collection(_colVentas)
          .doc(venta.id)
          .set(_toFirestore(venta));
      await AuditoriaService.registrar(
        accion: 'crear_venta',
        detalles: 'Boleta ${venta.numeroBoleta} — '
            '${venta.destinoLegible} — '
            '\$${venta.monto.toStringAsFixed(0)} '
            '(${venta.metodoPagoLegible})',
        documentoId: venta.id,
        coleccion: _colVentas,
      );
      return true;
    } catch (e) {
      print('Error al guardar venta: $e');
      return false;
    }
  }

  // Obtener todas las ventas (orden descendente por fecha)
  Future<List<Venta>> obtenerVentas() async {
    try {
      final snap = await _db
          .collection(_colVentas)
          .orderBy('fecha', descending: true)
          .get();
      return snap.docs.map((doc) => _fromFirestore(doc.data())).toList();
    } catch (e) {
      print('Error al obtener ventas: $e');
      return [];
    }
  }

  // Obtener ventas de hoy
  Future<List<Venta>> obtenerVentasHoy() async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

      final snap = await _db
          .collection(_colVentas)
          .where('fecha',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('fecha', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
          .get();
      return snap.docs.map((doc) => _fromFirestore(doc.data())).toList();
    } catch (e) {
      print('Error al obtener ventas de hoy: $e');
      return [];
    }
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
  Future<bool> eliminarVenta(String ventaId) async {
    print('ADVERTENCIA: Intento de eliminar venta bloqueado por seguridad');
    print('Usa anularVenta() en su lugar para mantener el historial');
    return false;
  }

  // FUNCIÓN DESHABILITADA POR SEGURIDAD EN PRODUCCIÓN
  Future<bool> limpiarVentas() async {
    print('ADVERTENCIA CRÍTICA: Intento de limpiar todas las ventas BLOQUEADO');
    return false;
  }

  // Limpiar solo las ventas del día actual
  Future<bool> limpiarVentasHoy() async {
    try {
      final ventasHoy = await obtenerVentasHoy();
      const batchSize = 500;
      for (int i = 0; i < ventasHoy.length; i += batchSize) {
        final batch = _db.batch();
        final chunk = ventasHoy.skip(i).take(batchSize);
        for (final venta in chunk) {
          batch.delete(_db.collection(_colVentas).doc(venta.id));
        }
        await batch.commit();
      }
      return true;
    } catch (e) {
      print('Error al limpiar ventas del día: $e');
      return false;
    }
  }

  // Obtener ventas por usuario
  Future<List<Venta>> obtenerVentasPorUsuario(String usuarioId) async {
    try {
      final snap = await _db
          .collection(_colVentas)
          .where('usuarioId', isEqualTo: usuarioId)
          .orderBy('fecha', descending: true)
          .get();
      return snap.docs.map((doc) => _fromFirestore(doc.data())).toList();
    } catch (e) {
      print('Error al obtener ventas por usuario: $e');
      return [];
    }
  }

  // Obtener ventas de hoy por usuario (requiere índice compuesto: usuarioId + fecha)
  Future<List<Venta>> obtenerVentasHoyPorUsuario(String usuarioId) async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

      final snap = await _db
          .collection(_colVentas)
          .where('usuarioId', isEqualTo: usuarioId)
          .where('fecha',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('fecha', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
          .get();
      return snap.docs.map((doc) => _fromFirestore(doc.data())).toList();
    } catch (e) {
      print('Error al obtener ventas de hoy por usuario: $e');
      return [];
    }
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

  // Importar ventas desde JSON string (para restaurar respaldo) — batch write
  Future<bool> importarVentasDesdeJson(String jsonString) async {
    try {
      final List<dynamic> ventasJson = jsonDecode(jsonString);
      final ventas = ventasJson.map((j) => Venta.fromJson(j)).toList();

      // Batch write en grupos de 500 (límite de Firestore)
      const batchSize = 500;
      for (int i = 0; i < ventas.length; i += batchSize) {
        final batch = _db.batch();
        final chunk = ventas.skip(i).take(batchSize);
        for (final venta in chunk) {
          batch.set(
            _db.collection(_colVentas).doc(venta.id),
            _toFirestore(venta),
          );
        }
        await batch.commit();
      }

      return true;
    } catch (e) {
      print('Error al importar ventas: $e');
      return false;
    }
  }

  // Anular una venta (actualiza el documento existente)
  Future<bool> anularVenta(
    String ventaId,
    String motivo,
    String usuarioNombre,
  ) async {
    try {
      final docRef = _db.collection(_colVentas).doc(ventaId);
      final snap = await docRef.get();

      if (!snap.exists) {
        print('Venta no encontrada');
        return false;
      }

      if (snap.data()?['anulada'] == true) {
        print('La venta ya está anulada');
        return false;
      }

      await docRef.update({
        'anulada': true,
        'motivoAnulacion': motivo,
        'fechaAnulacion': Timestamp.fromDate(DateTime.now()),
        'usuarioAnulacion': usuarioNombre,
      });
      await AuditoriaService.registrar(
        accion: 'anular_venta',
        detalles: 'Anulación de venta $ventaId — Motivo: $motivo',
        documentoId: ventaId,
        coleccion: _colVentas,
      );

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

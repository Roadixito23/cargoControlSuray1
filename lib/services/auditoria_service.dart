import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Modelo ─────────────────────────────────────────────────────────────────────

class RegistroAuditoria {
  final String id;
  final DateTime timestamp;
  final String usuarioId;
  final String usuarioNombre;
  final String accion;
  final String detalles;
  final String? documentoId;
  final String? coleccion;

  RegistroAuditoria({
    required this.id,
    required this.timestamp,
    required this.usuarioId,
    required this.usuarioNombre,
    required this.accion,
    required this.detalles,
    this.documentoId,
    this.coleccion,
  });

  factory RegistroAuditoria.fromFirestore(Map<String, dynamic> data) {
    return RegistroAuditoria(
      id: data['id'] as String? ?? '',
      timestamp: data['timestamp'] is Timestamp
          ? (data['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
      usuarioId: data['usuarioId'] as String? ?? '',
      usuarioNombre: data['usuarioNombre'] as String? ?? 'Desconocido',
      accion: data['accion'] as String? ?? '',
      detalles: data['detalles'] as String? ?? '',
      documentoId: data['documentoId'] as String?,
      coleccion: data['coleccion'] as String?,
    );
  }
}

// ── Servicio ───────────────────────────────────────────────────────────────────

class AuditoriaService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _col = 'auditoria';

  /// Registra una interacción en Firestore.
  /// Lee el usuario actual desde SharedPreferences (sesión activa).
  static Future<void> registrar({
    required String accion,
    required String detalles,
    String? documentoId,
    String? coleccion,
    String? usuarioIdOverride,
    String? usuarioNombreOverride,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final usuarioId =
          usuarioIdOverride ?? prefs.getString('usuarioActualId') ?? 'sistema';
      final usuarioNombre = usuarioNombreOverride ??
          prefs.getString('usuarioActualNombre') ??
          'Sistema';

      final id = '${DateTime.now().microsecondsSinceEpoch}';
      await _db.collection(_col).doc(id).set({
        'id': id,
        'timestamp': Timestamp.now(),
        'usuarioId': usuarioId,
        'usuarioNombre': usuarioNombre,
        'accion': accion,
        'detalles': detalles,
        'documentoId': documentoId,
        'coleccion': coleccion,
      });
    } catch (e) {
      // No interrumpir el flujo principal si el log falla
      print('Error al registrar auditoría: $e');
    }
  }

  /// Obtiene registros de auditoría con filtros opcionales.
  static Future<List<RegistroAuditoria>> obtenerRegistros({
    int limit = 200,
    String? usuarioId,
    String? accion,
    DateTime? desde,
    DateTime? hasta,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _db
          .collection(_col)
          .orderBy('timestamp', descending: true);

      if (usuarioId != null && usuarioId.isNotEmpty) {
        query = query.where('usuarioId', isEqualTo: usuarioId);
      }
      if (accion != null && accion.isNotEmpty) {
        query = query.where('accion', isEqualTo: accion);
      }
      if (desde != null) {
        query = query.where('timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(desde));
      }
      if (hasta != null) {
        final fin = DateTime(hasta.year, hasta.month, hasta.day, 23, 59, 59);
        query = query.where('timestamp',
            isLessThanOrEqualTo: Timestamp.fromDate(fin));
      }

      final snap = await query.limit(limit).get();
      return snap.docs
          .map((doc) => RegistroAuditoria.fromFirestore(doc.data()))
          .toList();
    } catch (e) {
      print('Error al obtener registros de auditoría: $e');
      return [];
    }
  }

  /// Obtiene la lista de usuarios únicos que tienen registros.
  static Future<List<Map<String, String>>> obtenerUsuariosConRegistros() async {
    try {
      final snap =
          await _db.collection(_col).orderBy('timestamp', descending: true).get();

      final vistos = <String>{};
      final resultado = <Map<String, String>>[];
      for (final doc in snap.docs) {
        final uid = doc.data()['usuarioId'] as String? ?? '';
        if (uid.isNotEmpty && !vistos.contains(uid)) {
          vistos.add(uid);
          resultado.add({
            'id': uid,
            'nombre': doc.data()['usuarioNombre'] as String? ?? uid,
          });
        }
      }
      return resultado;
    } catch (e) {
      return [];
    }
  }
}

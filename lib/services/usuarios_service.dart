import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auditoria_service.dart';

class Usuario {
  final String id;
  final String nombre;
  final String usuario;
  final String contrasena;
  final bool esAdmin;
  final DateTime fechaCreacion;
  /// Sucursal del usuario: 'aysen' o 'coyhaique'.
  /// Los administradores no tienen restricción por sucursal.
  final String sucursal;

  Usuario({
    required this.id,
    required this.nombre,
    required this.usuario,
    required this.contrasena,
    required this.esAdmin,
    required this.fechaCreacion,
    required this.sucursal,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'usuario': usuario,
      'contrasena': contrasena,
      'esAdmin': esAdmin,
      'fechaCreacion': fechaCreacion.toIso8601String(),
      'sucursal': sucursal,
    };
  }

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: json['id'] as String,
      nombre: json['nombre'] as String,
      usuario: json['usuario'] as String,
      contrasena: json['contrasena'] as String,
      esAdmin: json['esAdmin'] as bool? ?? false,
      fechaCreacion: json['fechaCreacion'] is String
          ? DateTime.parse(json['fechaCreacion'] as String)
          : (json['fechaCreacion'] as Timestamp).toDate(),
      sucursal: json['sucursal'] as String? ?? 'aysen',
    );
  }
}

class UsuariosService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _colUsuarios = 'usuarios';

  static SharedPreferences? _prefsCache;
  static Future<SharedPreferences> _getPrefs() async =>
      _prefsCache ??= await SharedPreferences.getInstance();

  // Contraseñas antiguas conocidas que deben ser migradas
  static const List<String> _contrasenasAnteriores = ['admin', '2026'];
  static const String _contrasenaActual = 'Suray2026\$';

  // Inicializar con usuario admin por defecto
  Future<void> inicializarUsuarioAdmin() async {
    try {
      final snap = await _db
          .collection(_colUsuarios)
          .where('usuario', isEqualTo: 'admin')
          .limit(1)
          .get();

      if (snap.docs.isEmpty) {
        // No existe admin, crearlo
        final id = DateTime.now().millisecondsSinceEpoch.toString();
        final admin = Usuario(
          id: id,
          nombre: 'Administrador',
          usuario: 'admin',
          contrasena: _contrasenaActual,
          esAdmin: true,
          fechaCreacion: DateTime.now(),
          sucursal: 'aysen',
        );
        await _db.collection(_colUsuarios).doc(id).set(admin.toJson());
      } else {
        // Existe: migrar contraseña antigua si aplica
        final doc = snap.docs.first;
        final contrasena = doc.data()['contrasena'] as String? ?? '';
        if (_contrasenasAnteriores.contains(contrasena)) {
          await _db
              .collection(_colUsuarios)
              .doc(doc.id)
              .update({'contrasena': _contrasenaActual});
        }
      }
    } catch (e) {
      print('Error al inicializar admin: $e');
    }
  }

  // Validar login
  Future<Usuario?> validarLogin(String usuario, String contrasena) async {
    try {
      final snap = await _db
          .collection(_colUsuarios)
          .where('usuario', isEqualTo: usuario)
          .limit(1)
          .get();

      if (snap.docs.isEmpty) return null;

      final data = snap.docs.first.data();
      if (data['contrasena'] != contrasena) return null;

      return Usuario.fromJson(data);
    } catch (e) {
      print('Error al validar login: $e');
      return null;
    }
  }

  // Guardar usuario actual en sesión (SharedPreferences) + Firebase anonymous auth
  Future<bool> guardarSesion(Usuario usuario) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setBool('isLoggedIn', true);
      await prefs.setString('usuarioActual', usuario.usuario);
      await prefs.setString('usuarioActualId', usuario.id);
      await prefs.setString('usuarioActualNombre', usuario.nombre);
      await prefs.setBool('esAdmin', usuario.esAdmin);
      await prefs.setString('sucursalActual', usuario.sucursal);

      // Autenticación anónima en Firebase para satisfacer las reglas de Firestore
      if (FirebaseAuth.instance.currentUser == null) {
        await FirebaseAuth.instance.signInAnonymously();
      }

      await AuditoriaService.registrar(
        accion: 'login',
        detalles: 'Inicio de sesión — ${usuario.nombre} (${usuario.usuario})',
        usuarioIdOverride: usuario.id,
        usuarioNombreOverride: usuario.nombre,
      );

      return true;
    } catch (e) {
      print('Error al guardar sesión: $e');
      return false;
    }
  }

  // Obtener sucursal del usuario actual en sesión
  Future<String> obtenerSucursalUsuarioActual() async {
    final prefs = await _getPrefs();
    return prefs.getString('sucursalActual') ?? 'aysen';
  }

  // Obtener usuario actual completo desde los campos de sesión en SharedPreferences
  Future<Usuario?> obtenerUsuarioActual() async {
    try {
      final prefs = await _getPrefs();
      final usuarioUsername = prefs.getString('usuarioActual');
      if (usuarioUsername == null) return null;
      return Usuario(
        id: prefs.getString('usuarioActualId') ?? '',
        nombre: prefs.getString('usuarioActualNombre') ?? usuarioUsername,
        usuario: usuarioUsername,
        contrasena: '',
        esAdmin: prefs.getBool('esAdmin') ?? false,
        fechaCreacion: DateTime.fromMillisecondsSinceEpoch(0),
        sucursal: prefs.getString('sucursalActual') ?? 'aysen',
      );
    } catch (e) {
      return null;
    }
  }

  // Obtener nombre de usuario actual
  Future<String?> obtenerNombreUsuarioActual() async {
    final prefs = await _getPrefs();
    return prefs.getString('usuarioActual');
  }

  // Verificar si el usuario actual es admin
  Future<bool> esUsuarioAdmin() async {
    final prefs = await _getPrefs();
    return prefs.getBool('esAdmin') ?? false;
  }

  // Guardar un usuario en Firestore
  Future<bool> guardarUsuario(Usuario usuario) async {
    try {
      final docRef = _db.collection(_colUsuarios).doc(usuario.id);
      final existeDoc = (await docRef.get()).exists;
      await docRef.set(usuario.toJson());
      await AuditoriaService.registrar(
        accion: existeDoc ? 'editar_usuario' : 'crear_usuario',
        detalles: '${existeDoc ? "Editado" : "Creado"} usuario '
            '"${usuario.nombre}" (${usuario.usuario}) — '
            'Sucursal: ${usuario.sucursal} — '
            'Admin: ${usuario.esAdmin ? "Sí" : "No"}',
        documentoId: usuario.id,
        coleccion: _colUsuarios,
      );
      return true;
    } catch (e) {
      print('Error al guardar usuario: $e');
      return false;
    }
  }

  // Obtener todos los usuarios
  Future<List<Usuario>> obtenerUsuarios() async {
    try {
      final snap = await _db.collection(_colUsuarios).get();
      return snap.docs
          .map((doc) => Usuario.fromJson(doc.data()))
          .toList();
    } catch (e) {
      print('Error al obtener usuarios: $e');
      return [];
    }
  }

  // Eliminar un usuario
  Future<bool> eliminarUsuario(String usuarioId) async {
    try {
      // Leer nombre antes de eliminar para el log
      final snap = await _db.collection(_colUsuarios).doc(usuarioId).get();
      final nombreUsuario = snap.data()?['nombre'] as String? ?? usuarioId;
      final usernameUsuario = snap.data()?['usuario'] as String? ?? '';

      await _db.collection(_colUsuarios).doc(usuarioId).delete();
      await AuditoriaService.registrar(
        accion: 'eliminar_usuario',
        detalles: 'Eliminado usuario "$nombreUsuario" ($usernameUsuario)',
        documentoId: usuarioId,
        coleccion: _colUsuarios,
      );
      return true;
    } catch (e) {
      print('Error al eliminar usuario: $e');
      return false;
    }
  }

  // Verificar si un nombre de usuario ya existe
  Future<bool> existeUsuario(String usuario, {String? excludeId}) async {
    try {
      final snap = await _db
          .collection(_colUsuarios)
          .where('usuario', isEqualTo: usuario)
          .get();

      if (excludeId == null) return snap.docs.isNotEmpty;
      return snap.docs.any((doc) => doc.data()['id'] != excludeId);
    } catch (e) {
      print('Error al verificar usuario: $e');
      return false;
    }
  }
}

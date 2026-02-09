import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class Usuario {
  final String id;
  final String nombre;
  final String usuario;
  final String contrasena;
  final bool esAdmin;
  final DateTime fechaCreacion;

  Usuario({
    required this.id,
    required this.nombre,
    required this.usuario,
    required this.contrasena,
    required this.esAdmin,
    required this.fechaCreacion,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'usuario': usuario,
      'contrasena': contrasena,
      'esAdmin': esAdmin,
      'fechaCreacion': fechaCreacion.toIso8601String(),
    };
  }

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: json['id'] as String,
      nombre: json['nombre'] as String,
      usuario: json['usuario'] as String,
      contrasena: json['contrasena'] as String,
      esAdmin: json['esAdmin'] as bool? ?? false,
      fechaCreacion: DateTime.parse(json['fechaCreacion'] as String),
    );
  }
}

class UsuariosService {
  static const String _usuariosKey = 'usuarios_guardados';

  // Inicializar con usuario admin por defecto
  Future<void> inicializarUsuarioAdmin() async {
    final usuarios = await obtenerUsuarios();
    if (usuarios.isEmpty) {
      final admin = Usuario(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        nombre: 'Administrador',
        usuario: 'admin',
        contrasena: 'admin',
        esAdmin: true,
        fechaCreacion: DateTime.now(),
      );
      await guardarUsuario(admin);
    }
  }

  // Validar login
  Future<Usuario?> validarLogin(String usuario, String contrasena) async {
    final usuarios = await obtenerUsuarios();
    try {
      return usuarios.firstWhere(
        (u) => u.usuario == usuario && u.contrasena == contrasena,
      );
    } catch (e) {
      return null;
    }
  }

  // Guardar usuario actual en sesión
  Future<bool> guardarSesion(Usuario usuario) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', true);
      await prefs.setString('usuarioActual', usuario.usuario);
      await prefs.setString('usuarioActualId', usuario.id);
      await prefs.setString('usuarioActualNombre', usuario.nombre);
      await prefs.setBool('esAdmin', usuario.esAdmin);
      return true;
    } catch (e) {
      print('Error al guardar sesión: $e');
      return false;
    }
  }

  // Obtener usuario actual completo
  Future<Usuario?> obtenerUsuarioActual() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final usuarioNombre = prefs.getString('usuarioActual');
      
      if (usuarioNombre == null) return null;
      
      final usuarios = await obtenerUsuarios();
      return usuarios.firstWhere(
        (u) => u.usuario == usuarioNombre,
        orElse: () => usuarios.first,
      );
    } catch (e) {
      return null;
    }
  }

  // Obtener nombre de usuario actual
  Future<String?> obtenerNombreUsuarioActual() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('usuarioActual');
  }

  // Verificar si el usuario actual es admin
  Future<bool> esUsuarioAdmin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('esAdmin') ?? false;
  }

  // Guardar un usuario
  Future<bool> guardarUsuario(Usuario usuario) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final usuarios = await obtenerUsuarios();

      // Verificar si el usuario ya existe
      final index = usuarios.indexWhere((u) => u.id == usuario.id);
      if (index != -1) {
        usuarios[index] = usuario;
      } else {
        usuarios.add(usuario);
      }

      final usuariosJson = usuarios.map((u) => u.toJson()).toList();
      final usuariosString = jsonEncode(usuariosJson);

      await prefs.setString(_usuariosKey, usuariosString);
      return true;
    } catch (e) {
      print('Error al guardar usuario: $e');
      return false;
    }
  }

  // Obtener todos los usuarios
  Future<List<Usuario>> obtenerUsuarios() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final usuariosString = prefs.getString(_usuariosKey);

      if (usuariosString == null || usuariosString.isEmpty) {
        return [];
      }

      final List<dynamic> usuariosJson = jsonDecode(usuariosString);
      return usuariosJson.map((json) => Usuario.fromJson(json)).toList();
    } catch (e) {
      print('Error al obtener usuarios: $e');
      return [];
    }
  }

  // Eliminar un usuario
  Future<bool> eliminarUsuario(String usuarioId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final usuarios = await obtenerUsuarios();

      usuarios.removeWhere((usuario) => usuario.id == usuarioId);

      final usuariosJson = usuarios.map((u) => u.toJson()).toList();
      final usuariosString = jsonEncode(usuariosJson);

      await prefs.setString(_usuariosKey, usuariosString);
      return true;
    } catch (e) {
      print('Error al eliminar usuario: $e');
      return false;
    }
  }

  // Verificar si un nombre de usuario ya existe
  Future<bool> existeUsuario(String usuario, {String? excludeId}) async {
    final usuarios = await obtenerUsuarios();
    return usuarios.any(
      (u) => u.usuario == usuario && u.id != excludeId,
    );
  }
}

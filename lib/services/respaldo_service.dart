import 'dart:convert';
import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'ventas_service.dart';
import 'usuarios_service.dart';

class RespaldoService {
  final VentasService _ventasService = VentasService();
  final UsuariosService _usuariosService = UsuariosService();

  // Crear respaldo completo del sistema
  Future<String?> crearRespaldo() async {
    try {
      // Obtener directorio de documentos
      final directory = await getApplicationDocumentsDirectory();
      final respaldosDir = Directory('${directory.path}/respaldos_cargo_control');
      
      // Crear directorio si no existe
      if (!await respaldosDir.exists()) {
        await respaldosDir.create(recursive: true);
      }

      // Generar nombre de archivo con fecha y hora
      final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
      final fileName = 'respaldo_$timestamp.json';
      final file = File('${respaldosDir.path}/$fileName');

      // Obtener datos
      final ventasJson = await _ventasService.exportarVentasAJson();
      final usuarios = await _usuariosService.obtenerUsuarios();
      final usuariosJson = usuarios.map((u) => u.toJson()).toList();

      // Crear estructura de respaldo
      final respaldo = {
        'version': '1.0',
        'fecha': DateTime.now().toIso8601String(),
        'ventas': jsonDecode(ventasJson),
        'usuarios': usuariosJson,
      };

      // Guardar archivo
      await file.writeAsString(jsonEncode(respaldo));

      return file.path;
    } catch (e) {
      print('Error al crear respaldo: $e');
      return null;
    }
  }

  // Restaurar desde archivo de respaldo
  Future<bool> restaurarRespaldo(String filePath) async {
    try {
      final file = File(filePath);
      
      if (!await file.exists()) {
        print('El archivo de respaldo no existe');
        return false;
      }

      // Leer archivo
      final contents = await file.readAsString();
      final respaldo = jsonDecode(contents);

      // Validar estructura
      if (respaldo['ventas'] == null || respaldo['usuarios'] == null) {
        print('Archivo de respaldo inválido');
        return false;
      }

      // Restaurar ventas
      final ventasJson = jsonEncode(respaldo['ventas']);
      await _ventasService.importarVentasDesdeJson(ventasJson);

      // Restaurar usuarios (excepto admin por seguridad)
      final List<dynamic> usuariosJson = respaldo['usuarios'];
      for (var usuarioJson in usuariosJson) {
        // No sobrescribir el usuario admin
        if (usuarioJson['usuario'] != 'admin') {
          final usuario = Usuario.fromJson(usuarioJson);
          await _usuariosService.guardarUsuario(usuario);
        }
      }

      return true;
    } catch (e) {
      print('Error al restaurar respaldo: $e');
      return false;
    }
  }

  // Listar archivos de respaldo disponibles
  Future<List<FileSystemEntity>> listarRespaldos() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final respaldosDir = Directory('${directory.path}/respaldos_cargo_control');
      
      if (!await respaldosDir.exists()) {
        return [];
      }

      final files = respaldosDir.listSync()
          .where((file) => file.path.endsWith('.json'))
          .toList();
      
      // Ordenar por fecha (más reciente primero)
      files.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
      
      return files;
    } catch (e) {
      print('Error al listar respaldos: $e');
      return [];
    }
  }

  // Eliminar archivo de respaldo
  Future<bool> eliminarRespaldo(String filePath) async {
    try {
      final file = File(filePath);
      
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      
      return false;
    } catch (e) {
      print('Error al eliminar respaldo: $e');
      return false;
    }
  }

  // Exportar ventas a CSV
  Future<String?> exportarVentasACsv() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final exportDir = Directory('${directory.path}/exportaciones_cargo_control');
      
      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }

      final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
      final fileName = 'ventas_$timestamp.csv';
      final file = File('${exportDir.path}/$fileName');

      final ventas = await _ventasService.obtenerVentas();
      
      // Crear CSV
      final buffer = StringBuffer();
      buffer.writeln('Número Boleta,Fecha,Monto,Método Pago,Destino,Item,Tipo Producto,Destinatario,Remitente,Usuario');
      
      for (var venta in ventas) {
        final fecha = DateFormat('dd/MM/yyyy HH:mm').format(venta.fecha);
        buffer.writeln(
          '${venta.numeroBoleta},$fecha,${venta.monto},${venta.metodoPagoLegible},'
          '${venta.destinoLegible},${venta.item},${venta.tipoProducto},'
          '${venta.destinatario},${venta.remitente},${venta.usuarioNombre}'
        );
      }

      await file.writeAsString(buffer.toString());
      return file.path;
    } catch (e) {
      print('Error al exportar CSV: $e');
      return null;
    }
  }

  // Obtener ruta del directorio de respaldos
  Future<String> obtenerDirectorioRespaldos() async {
    final directory = await getApplicationDocumentsDirectory();
    return '${directory.path}/respaldos_cargo_control';
  }
}

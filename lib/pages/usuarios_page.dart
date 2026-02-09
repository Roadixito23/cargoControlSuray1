import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/usuarios_service.dart';

class UsuariosPage extends StatefulWidget {
  const UsuariosPage({super.key});

  @override
  State<UsuariosPage> createState() => _UsuariosPageState();
}

class _UsuariosPageState extends State<UsuariosPage> {
  final UsuariosService _usuariosService = UsuariosService();
  List<Usuario> _usuarios = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _cargarUsuarios();
  }

  Future<void> _cargarUsuarios() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final usuarios = await _usuariosService.obtenerUsuarios();
      setState(() {
        _usuarios = usuarios;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar usuarios: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _mostrarDialogoUsuario({Usuario? usuario}) async {
    final nombreController =
        TextEditingController(text: usuario?.nombre ?? '');
    final usuarioController =
        TextEditingController(text: usuario?.usuario ?? '');
    final contrasenaController =
        TextEditingController(text: usuario?.contrasena ?? '');
    bool esAdmin = usuario?.esAdmin ?? false;

    final resultado = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(usuario == null ? 'Nuevo Usuario' : 'Editar Usuario'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nombreController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre Completo',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: usuarioController,
                  decoration: const InputDecoration(
                    labelText: 'Usuario',
                    border: OutlineInputBorder(),
                  ),
                  enabled: usuario == null,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: contrasenaController,
                  decoration: const InputDecoration(
                    labelText: 'Contraseña',
                    border: OutlineInputBorder(),
                  ),
                  obscureText: true,
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('¿Es Administrador?'),
                  value: esAdmin,
                  onChanged: (value) {
                    setDialogState(() {
                      esAdmin = value;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final nombre = nombreController.text.trim();
                final usuarioNombre = usuarioController.text.trim();
                final contrasena = contrasenaController.text.trim();

                if (nombre.isEmpty ||
                    usuarioNombre.isEmpty ||
                    contrasena.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Todos los campos son obligatorios'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                // Verificar si el usuario ya existe
                final existe = await _usuariosService.existeUsuario(
                  usuarioNombre,
                  excludeId: usuario?.id,
                );

                if (existe) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('El nombre de usuario ya existe'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                  return;
                }

                final nuevoUsuario = Usuario(
                  id: usuario?.id ??
                      DateTime.now().millisecondsSinceEpoch.toString(),
                  nombre: nombre,
                  usuario: usuarioNombre,
                  contrasena: contrasena,
                  esAdmin: esAdmin,
                  fechaCreacion: usuario?.fechaCreacion ?? DateTime.now(),
                );

                final guardado =
                    await _usuariosService.guardarUsuario(nuevoUsuario);
                
                if (context.mounted) {
                  Navigator.of(context).pop(guardado);
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (resultado == true) {
      await _cargarUsuarios();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Usuario guardado exitosamente'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _confirmarEliminar(Usuario usuario) async {
    // No permitir eliminar al usuario admin por seguridad
    if (usuario.usuario == 'admin') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se puede eliminar el usuario administrador'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Usuario'),
        content: Text(
          '¿Estás seguro de eliminar al usuario "${usuario.nombre}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      final eliminado = await _usuariosService.eliminarUsuario(usuario.id);
      if (eliminado && mounted) {
        await _cargarUsuarios();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Usuario eliminado exitosamente'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatoFecha = DateFormat('dd/MM/yyyy');

    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Usuarios del Sistema',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed: () => _mostrarDialogoUsuario(),
                                icon: const Icon(Icons.add),
                                label: const Text('Nuevo Usuario'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue.shade700,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          if (_usuarios.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(32.0),
                              child: Center(
                                child: Text(
                                  'No hay usuarios registrados',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ),
                            )
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _usuarios.length,
                              separatorBuilder: (context, index) =>
                                  const Divider(),
                              itemBuilder: (context, index) {
                                final usuario = _usuarios[index];
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: usuario.esAdmin
                                        ? Colors.red.shade100
                                        : Colors.blue.shade100,
                                    child: Icon(
                                      usuario.esAdmin
                                          ? Icons.admin_panel_settings
                                          : Icons.person,
                                      color: usuario.esAdmin
                                          ? Colors.red.shade700
                                          : Colors.blue.shade700,
                                    ),
                                  ),
                                  title: Text(
                                    usuario.nombre,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Usuario: ${usuario.usuario}'),
                                      Text(
                                        'Creado: ${formatoFecha.format(usuario.fechaCreacion)}',
                                      ),
                                      if (usuario.esAdmin)
                                        const Text(
                                          'Administrador',
                                          style: TextStyle(
                                            color: Colors.red,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: () =>
                                            _mostrarDialogoUsuario(
                                                usuario: usuario),
                                        tooltip: 'Editar',
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        onPressed: () =>
                                            _confirmarEliminar(usuario),
                                        tooltip: 'Eliminar',
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

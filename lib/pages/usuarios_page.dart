import 'package:flutter/material.dart';
import '../services/usuarios_service.dart';

class UsuariosPage extends StatefulWidget {
  const UsuariosPage({super.key});

  @override
  State<UsuariosPage> createState() => _UsuariosPageState();
}

class _UsuariosPageState extends State<UsuariosPage> {
  static const Color _navy = Color(0xFF3D4A8A);

  final UsuariosService _usuariosService = UsuariosService();
  List<Usuario> _usuarios = [];
  bool _isLoading = true;
  bool _isSaving = false;

  // Estado del formulario lateral
  Usuario? _usuarioSeleccionado;
  bool _mostrandoFormulario = false;

  final _nombreController = TextEditingController();
  final _usuarioController = TextEditingController();
  final _contrasenaController = TextEditingController();
  bool _esAdmin = false;
  bool _obscureContrasena = true;
  String _sucursal = 'aysen';

  @override
  void initState() {
    super.initState();
    _cargarUsuarios();
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _usuarioController.dispose();
    _contrasenaController.dispose();
    super.dispose();
  }

  // ── Carga ─────────────────────────────────────────────────────────────────

  Future<void> _cargarUsuarios() async {
    setState(() => _isLoading = true);
    try {
      final usuarios = await _usuariosService.obtenerUsuarios();
      setState(() {
        _usuarios = usuarios;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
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

  // ── Control del formulario ────────────────────────────────────────────────

  void _abrirFormularioNuevo() {
    setState(() {
      _usuarioSeleccionado = null;
      _nombreController.clear();
      _usuarioController.clear();
      _contrasenaController.clear();
      _esAdmin = false;
      _sucursal = 'aysen';
      _obscureContrasena = true;
      _mostrandoFormulario = true;
    });
  }

  void _abrirFormularioEdicion(Usuario usuario) {
    setState(() {
      _usuarioSeleccionado = usuario;
      _nombreController.text = usuario.nombre;
      _usuarioController.text = usuario.usuario;
      _contrasenaController.text = usuario.contrasena;
      _esAdmin = usuario.esAdmin;
      _sucursal = usuario.sucursal;
      _obscureContrasena = true;
      _mostrandoFormulario = true;
    });
  }

  void _cancelarFormulario() {
    setState(() {
      _mostrandoFormulario = false;
      _usuarioSeleccionado = null;
    });
  }

  Future<void> _guardarUsuario() async {
    final nombre = _nombreController.text.trim();
    final usuarioNombre = _usuarioController.text.trim();
    final contrasena = _contrasenaController.text.trim();
    final messenger = ScaffoldMessenger.of(context);

    if (nombre.isEmpty || usuarioNombre.isEmpty || contrasena.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Todos los campos son obligatorios'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final existe = await _usuariosService.existeUsuario(
      usuarioNombre,
      excludeId: _usuarioSeleccionado?.id,
    );

    if (existe) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('El nombre de usuario ya existe'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => _isSaving = false);
      return;
    }

    final nuevoUsuario = Usuario(
      id: _usuarioSeleccionado?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      nombre: nombre,
      usuario: usuarioNombre,
      contrasena: contrasena,
      esAdmin: _esAdmin,
      fechaCreacion: _usuarioSeleccionado?.fechaCreacion ?? DateTime.now(),
      sucursal: _sucursal,
    );

    final guardado = await _usuariosService.guardarUsuario(nuevoUsuario);
    setState(() => _isSaving = false);

    if (guardado && mounted) {
      await _cargarUsuarios();
      setState(() {
        _mostrandoFormulario = false;
        _usuarioSeleccionado = null;
      });
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Usuario guardado exitosamente'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _confirmarEliminar(Usuario usuario) async {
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
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red,
                foregroundColor: Colors.white),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      final eliminado = await _usuariosService.eliminarUsuario(usuario.id);
      if (eliminado && mounted) {
        // Si se está editando el usuario eliminado, cerrar el formulario
        if (_usuarioSeleccionado?.id == usuario.id) {
          _cancelarFormulario();
        }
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

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Panel izquierdo: lista de usuarios ─────────────────────────
            Expanded(
              flex: 5,
              child: _LeftPanel(
                usuarios: _usuarios,
                isLoading: _isLoading,
                usuarioSeleccionadoId: _usuarioSeleccionado?.id,
                onNuevo: _abrirFormularioNuevo,
                onEditar: _abrirFormularioEdicion,
                onEliminar: _confirmarEliminar,
              ),
            ),

            const SizedBox(width: 20),

            // ── Panel derecho: formulario ───────────────────────────────────
            Expanded(
              flex: 4,
              child: _mostrandoFormulario
                  ? _FormPanel(
                      navy: _navy,
                      esNuevo: _usuarioSeleccionado == null,
                      nombreController: _nombreController,
                      usuarioController: _usuarioController,
                      contrasenaController: _contrasenaController,
                      esAdmin: _esAdmin,
                      obscureContrasena: _obscureContrasena,
                      sucursal: _sucursal,
                      isSaving: _isSaving,
                      onTogglePassword: () =>
                          setState(() => _obscureContrasena = !_obscureContrasena),
                      onAdminChanged: (v) => setState(() => _esAdmin = v),
                      onSucursalChanged: (v) => setState(() => _sucursal = v),
                      onGuardar: _guardarUsuario,
                      onCancelar: _cancelarFormulario,
                    )
                  : _EmptyFormPanel(navy: _navy, onNuevo: _abrirFormularioNuevo),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Panel izquierdo ────────────────────────────────────────────────────────────

class _LeftPanel extends StatelessWidget {
  const _LeftPanel({
    required this.usuarios,
    required this.isLoading,
    required this.usuarioSeleccionadoId,
    required this.onNuevo,
    required this.onEditar,
    required this.onEliminar,
  });

  final List<Usuario> usuarios;
  final bool isLoading;
  final String? usuarioSeleccionadoId;
  final VoidCallback onNuevo;
  final void Function(Usuario) onEditar;
  final void Function(Usuario) onEliminar;

  static const Color _navy = Color(0xFF3D4A8A);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            decoration: BoxDecoration(
              color: _navy,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.manage_accounts,
                    color: Colors.white, size: 26),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Usuarios del Sistema',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: onNuevo,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Nuevo'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _navy,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    textStyle: const TextStyle(fontWeight: FontWeight.bold),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Lista
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : usuarios.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.people_outline,
                                size: 56,
                                color: Colors.grey.shade300),
                            const SizedBox(height: 12),
                            Text(
                              'No hay usuarios registrados',
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: usuarios.length,
                        separatorBuilder: (_, __) => const Divider(
                          height: 1,
                          indent: 72,
                          endIndent: 16,
                        ),
                        itemBuilder: (context, index) {
                          final u = usuarios[index];
                          final isSelected = u.id == usuarioSeleccionadoId;
                          return _UsuarioTile(
                            usuario: u,
                            isSelected: isSelected,
                            onEditar: () => onEditar(u),
                            onEliminar: () => onEliminar(u),
                          );
                        },
                      ),
          ),

          // Footer con contador
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(20),
              ),
              border: Border(
                top: BorderSide(color: Colors.grey.shade200),
              ),
            ),
            child: Text(
              '${usuarios.length} usuario${usuarios.length == 1 ? '' : 's'} registrado${usuarios.length == 1 ? '' : 's'}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Tile de usuario en la lista ────────────────────────────────────────────────

class _UsuarioTile extends StatelessWidget {
  const _UsuarioTile({
    required this.usuario,
    required this.isSelected,
    required this.onEditar,
    required this.onEliminar,
  });

  final Usuario usuario;
  final bool isSelected;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;

  MaterialColor get _sucursalColor =>
      usuario.sucursal == 'aysen' ? Colors.deepPurple : Colors.teal;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onEditar,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF3D4A8A).withValues(alpha: 0.07)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: isSelected
              ? Border.all(
                  color: const Color(0xFF3D4A8A).withValues(alpha: 0.3))
              : null,
        ),
        child: Row(
          children: [
            // Avatar
            CircleAvatar(
              radius: 22,
              backgroundColor: usuario.esAdmin
                  ? Colors.red.shade100
                  : _sucursalColor.withValues(alpha: 0.15),
              child: Icon(
                usuario.esAdmin
                    ? Icons.admin_panel_settings
                    : Icons.person_outline,
                color: usuario.esAdmin
                    ? Colors.red.shade600
                    : _sucursalColor.shade600,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    usuario.nombre,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '@${usuario.usuario}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      if (usuario.esAdmin) ...[
                        _Chip(
                          label: 'Admin',
                          color: Colors.red.shade600,
                          bg: Colors.red.shade50,
                        ),
                        const SizedBox(width: 5),
                      ],
                      _Chip(
                        label: usuario.sucursal == 'aysen'
                            ? 'Aysén'
                            : 'Coyhaique',
                        color: _sucursalColor.shade700,
                        bg: _sucursalColor.withValues(alpha: 0.08),
                        icon: Icons.location_city,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Acciones
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ActionIcon(
                  icon: Icons.edit_outlined,
                  tooltip: 'Editar',
                  color: Colors.blueGrey.shade400,
                  onTap: onEditar,
                ),
                _ActionIcon(
                  icon: Icons.delete_outline,
                  tooltip: 'Eliminar',
                  color: Colors.red.shade300,
                  onTap: onEliminar,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.color,
    required this.bg,
    this.icon,
  });

  final String label;
  final Color color;
  final Color bg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}

// ── Panel derecho vacío ────────────────────────────────────────────────────────

class _EmptyFormPanel extends StatelessWidget {
  const _EmptyFormPanel({required this.navy, required this.onNuevo});

  final Color navy;
  final VoidCallback onNuevo;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: navy.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.person_add_outlined,
                  size: 36, color: navy.withValues(alpha: 0.5)),
            ),
            const SizedBox(height: 20),
            Text(
              'Selecciona un usuario\npara editarlo',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 15,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: onNuevo,
              icon: const Icon(Icons.add),
              label: const Text('Crear nuevo usuario'),
              style: OutlinedButton.styleFrom(
                foregroundColor: navy,
                side: BorderSide(color: navy.withValues(alpha: 0.4), width: 1.5),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Panel de formulario ────────────────────────────────────────────────────────

class _FormPanel extends StatelessWidget {
  const _FormPanel({
    required this.navy,
    required this.esNuevo,
    required this.nombreController,
    required this.usuarioController,
    required this.contrasenaController,
    required this.esAdmin,
    required this.obscureContrasena,
    required this.sucursal,
    required this.isSaving,
    required this.onTogglePassword,
    required this.onAdminChanged,
    required this.onSucursalChanged,
    required this.onGuardar,
    required this.onCancelar,
  });

  final Color navy;
  final bool esNuevo;
  final TextEditingController nombreController;
  final TextEditingController usuarioController;
  final TextEditingController contrasenaController;
  final bool esAdmin;
  final bool obscureContrasena;
  final String sucursal;
  final bool isSaving;
  final VoidCallback onTogglePassword;
  final void Function(bool) onAdminChanged;
  final void Function(String) onSucursalChanged;
  final VoidCallback onGuardar;
  final VoidCallback onCancelar;

  InputDecoration _fieldDecoration(String label, {String? helper}) {
    return InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 2,
      labelStyle: const TextStyle(color: Colors.blueGrey, fontSize: 14),
      floatingLabelStyle: TextStyle(color: navy, fontSize: 12),
      enabledBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: Color(0xFFCDD0DE), width: 1.5),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: navy, width: 2),
      ),
      border: const UnderlineInputBorder(),
      isDense: true,
      contentPadding: const EdgeInsets.only(bottom: 8, top: 12),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header del formulario
          Container(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
            decoration: BoxDecoration(
              color: esNuevo
                  ? navy
                  : const Color(0xFF2E7D6E), // tono diferente para edición
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  esNuevo ? Icons.person_add_outlined : Icons.edit_outlined,
                  color: Colors.white,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Text(
                  esNuevo ? 'Nuevo Usuario' : 'Editar Usuario',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),

          // Cuerpo del formulario
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 28, 28, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nombre completo
                  TextField(
                    controller: nombreController,
                    decoration: _fieldDecoration(
                      'Nombre Completo',
                      helper:
                          'Aparece en el comprobante de carga (ticket impreso)',
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 24),

                  // Usuario
                  TextField(
                    controller: usuarioController,
                    decoration: _fieldDecoration(
                      'Usuario',
                      helper: 'Nombre de usuario para iniciar sesión',
                    ),
                    enabled: esNuevo,
                    style: TextStyle(
                      color: esNuevo ? null : Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Contraseña
                  TextField(
                    controller: contrasenaController,
                    obscureText: obscureContrasena,
                    decoration: _fieldDecoration('Contraseña').copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureContrasena
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: Colors.blueGrey,
                          size: 20,
                        ),
                        onPressed: onTogglePassword,
                        splashRadius: 16,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Sucursal
                  Text(
                    'Sucursal',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blueGrey.shade400,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _SucursalButton(
                          label: 'Aysén',
                          selected: sucursal == 'aysen',
                          color: Colors.deepPurple,
                          onTap: () => onSucursalChanged('aysen'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _SucursalButton(
                          label: 'Coyhaique',
                          selected: sucursal == 'coyhaique',
                          color: Colors.teal,
                          onTap: () => onSucursalChanged('coyhaique'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    sucursal == 'aysen'
                        ? 'Solo podrá registrar envíos desde Aysén'
                        : 'Solo podrá registrar envíos desde Coyhaique',
                    style: TextStyle(
                      fontSize: 11,
                      color: sucursal == 'aysen'
                          ? Colors.deepPurple.shade400
                          : Colors.teal.shade400,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Administrador
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: SwitchListTile(
                      title: const Text(
                        '¿Es Administrador?',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                      subtitle: const Text(
                        'Puede registrar envíos desde ambas sucursales',
                        style: TextStyle(fontSize: 11),
                      ),
                      value: esAdmin,
                      activeColor: Colors.red.shade600,
                      activeTrackColor: Colors.red.shade200,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      onChanged: onAdminChanged,
                    ),
                  ),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),

          // Botones de acción
          Container(
            padding: const EdgeInsets.fromLTRB(28, 16, 28, 24),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(20),
              ),
              border: Border(
                top: BorderSide(color: Colors.grey.shade200),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isSaving ? null : onCancelar,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: Colors.grey.shade300),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: isSaving ? null : onGuardar,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          esNuevo ? navy : const Color(0xFF2E7D6E),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            esNuevo ? 'Crear Usuario' : 'Guardar Cambios',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Botón de selección de sucursal ────────────────────────────────────────────

class _SucursalButton extends StatelessWidget {
  const _SucursalButton({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final MaterialColor color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 13),
          backgroundColor: selected ? color.shade600 : Colors.transparent,
          foregroundColor: selected ? Colors.white : color.shade600,
          side: BorderSide(
            color: selected ? color.shade600 : color.shade300,
            width: selected ? 2 : 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: selected ? Colors.white : color.shade600,
          ),
        ),
      ),
    );
  }
}

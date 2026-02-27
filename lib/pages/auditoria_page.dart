import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/auditoria_service.dart';

class AuditoriaPage extends StatefulWidget {
  const AuditoriaPage({super.key});

  @override
  State<AuditoriaPage> createState() => _AuditoriaPageState();
}

class _AuditoriaPageState extends State<AuditoriaPage> {
  List<RegistroAuditoria> _registros = [];
  List<Map<String, String>> _usuarios = [];
  bool _isLoading = true;

  // Filtros
  String _filtroAccion = '';
  String _filtroUsuarioId = '';
  DateTime? _desde;
  DateTime? _hasta;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _isLoading = true);
    try {
      final resultados = await Future.wait([
        AuditoriaService.obtenerRegistros(
          limit: 300,
          usuarioId: _filtroUsuarioId.isEmpty ? null : _filtroUsuarioId,
          accion: _filtroAccion.isEmpty ? null : _filtroAccion,
          desde: _desde,
          hasta: _hasta,
        ),
        AuditoriaService.obtenerUsuariosConRegistros(),
      ]);
      setState(() {
        _registros = resultados[0] as List<RegistroAuditoria>;
        _usuarios = resultados[1] as List<Map<String, String>>;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar auditoría: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  void _limpiarFiltros() {
    setState(() {
      _filtroAccion = '';
      _filtroUsuarioId = '';
      _desde = null;
      _hasta = null;
    });
    _cargar();
  }

  Future<void> _seleccionarFecha(bool esDesde) async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      locale: const Locale('es', 'CL'),
    );
    if (fecha != null) {
      setState(() => esDesde ? _desde = fecha : _hasta = fecha);
      _cargar();
    }
  }

  // ── Helpers de presentación ───────────────────────────────────────────────────

  static const Map<String, _AccionInfo> _infoAccion = {
    'login': _AccionInfo(
        label: 'Inicio sesión',
        icon: Icons.login,
        color: Color(0xFF2E7D32)),
    'logout': _AccionInfo(
        label: 'Cierre sesión',
        icon: Icons.logout,
        color: Color(0xFFE65100)),
    'crear_venta': _AccionInfo(
        label: 'Nueva venta',
        icon: Icons.receipt_long,
        color: Color(0xFF1565C0)),
    'anular_venta': _AccionInfo(
        label: 'Anulación',
        icon: Icons.cancel,
        color: Color(0xFFC62828)),
    'crear_usuario': _AccionInfo(
        label: 'Crear usuario',
        icon: Icons.person_add,
        color: Color(0xFF6A1B9A)),
    'editar_usuario': _AccionInfo(
        label: 'Editar usuario',
        icon: Icons.manage_accounts,
        color: Color(0xFF00695C)),
    'eliminar_usuario': _AccionInfo(
        label: 'Eliminar usuario',
        icon: Icons.person_remove,
        color: Color(0xFFB71C1C)),
  };

  _AccionInfo _info(String accion) =>
      _infoAccion[accion] ??
      const _AccionInfo(
          label: 'Acción',
          icon: Icons.info_outline,
          color: Color(0xFF546E7A));

  static const List<Map<String, String>> _opcionesAccion = [
    {'value': '', 'label': 'Todas'},
    {'value': 'login', 'label': 'Inicio sesión'},
    {'value': 'logout', 'label': 'Cierre sesión'},
    {'value': 'crear_venta', 'label': 'Nueva venta'},
    {'value': 'anular_venta', 'label': 'Anulación'},
    {'value': 'crear_usuario', 'label': 'Crear usuario'},
    {'value': 'editar_usuario', 'label': 'Editar usuario'},
    {'value': 'eliminar_usuario', 'label': 'Eliminar usuario'},
  ];

  // ── Build ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          _buildFiltros(),
          _buildContador(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _registros.isEmpty
                    ? _buildVacio()
                    : _buildLista(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _cargar,
        tooltip: 'Actualizar',
        child: const Icon(Icons.refresh),
      ),
    );
  }

  Widget _buildFiltros() {
    final hayFiltros =
        _filtroAccion.isNotEmpty || _filtroUsuarioId.isNotEmpty ||
            _desde != null || _hasta != null;
    final fmt = DateFormat('dd/MM/yy');

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.filter_list, size: 18),
                const SizedBox(width: 6),
                const Text('Filtros',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const Spacer(),
                if (hayFiltros)
                  TextButton.icon(
                    onPressed: _limpiarFiltros,
                    icon: const Icon(Icons.clear, size: 16),
                    label: const Text('Limpiar'),
                    style: TextButton.styleFrom(
                        foregroundColor: Colors.red,
                        padding: EdgeInsets.zero),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                // Filtro por acción
                Expanded(
                  child: DropdownButtonFormField<String>(
                    // ignore: deprecated_member_use
                    value: _filtroAccion,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de acción',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: _opcionesAccion
                        .map((o) => DropdownMenuItem(
                              value: o['value'],
                              child: Text(o['label']!),
                            ))
                        .toList(),
                    onChanged: (v) {
                      setState(() => _filtroAccion = v ?? '');
                      _cargar();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                // Filtro por usuario
                Expanded(
                  child: DropdownButtonFormField<String>(
                    // ignore: deprecated_member_use
                    value: _filtroUsuarioId.isEmpty ? '' : _filtroUsuarioId,
                    decoration: const InputDecoration(
                      labelText: 'Usuario',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('Todos')),
                      ..._usuarios.map((u) => DropdownMenuItem(
                            value: u['id'],
                            child: Text(u['nombre'] ?? u['id']!),
                          )),
                    ],
                    onChanged: (v) {
                      setState(() => _filtroUsuarioId = v ?? '');
                      _cargar();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Filtros de fecha
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(_desde != null
                        ? 'Desde: ${fmt.format(_desde!)}'
                        : 'Fecha inicio'),
                    onPressed: () => _seleccionarFecha(true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(_hasta != null
                        ? 'Hasta: ${fmt.format(_hasta!)}'
                        : 'Fecha fin'),
                    onPressed: () => _seleccionarFecha(false),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContador() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Text(
            '${_registros.length} registro${_registros.length == 1 ? "" : "s"}',
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildVacio() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'Sin registros',
            style: TextStyle(fontSize: 16, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Widget _buildLista() {
    final fmtFecha = DateFormat('dd/MM/yyyy');
    final fmtHora = DateFormat('HH:mm:ss');

    // Agrupar por día
    final Map<String, List<RegistroAuditoria>> porDia = {};
    for (final r in _registros) {
      final dia = fmtFecha.format(r.timestamp);
      porDia.putIfAbsent(dia, () => []).add(r);
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
      itemCount: porDia.length,
      itemBuilder: (context, i) {
        final dia = porDia.keys.elementAt(i);
        final registrosDia = porDia[dia]!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                dia,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            Card(
              margin: EdgeInsets.zero,
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              child: Column(
                children: registrosDia
                    .asMap()
                    .entries
                    .map((entry) {
                      final idx = entry.key;
                      final r = entry.value;
                      final info = _info(r.accion);
                      return Column(
                        children: [
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 4),
                            leading: CircleAvatar(
                              radius: 20,
                              backgroundColor:
                                  info.color.withValues(alpha: 0.12),
                              child: Icon(info.icon,
                                  color: info.color, size: 20),
                            ),
                            title: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: info.color.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                        color:
                                            info.color.withValues(alpha: 0.4)),
                                  ),
                                  child: Text(
                                    info.label,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: info.color,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    r.usuarioNombre,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 2),
                                Text(
                                  r.detalles,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  fmtHora.format(r.timestamp),
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade500),
                                ),
                              ],
                            ),
                            isThreeLine: true,
                          ),
                          if (idx < registrosDia.length - 1)
                            Divider(
                                height: 1,
                                indent: 54,
                                color: Colors.grey.shade200),
                        ],
                      );
                    })
                    .toList(),
              ),
            ),
            const SizedBox(height: 12),
          ],
        );
      },
    );
  }
}

// ── Clase auxiliar de metadatos de acción ─────────────────────────────────────

class _AccionInfo {
  final String label;
  final IconData icon;
  final Color color;
  const _AccionInfo(
      {required this.label, required this.icon, required this.color});
}

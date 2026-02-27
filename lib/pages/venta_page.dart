import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/venta.dart';
import '../services/ventas_service.dart';
import '../services/usuarios_service.dart';
import '../services/pdf_service.dart';

class VentaPage extends StatefulWidget {
  const VentaPage({super.key});

  @override
  State<VentaPage> createState() => _VentaPageState();
}

class _VentaPageState extends State<VentaPage>
    with SingleTickerProviderStateMixin {
  static const Color _navy = Color(0xFF3D4A8A);

  final VentasService _ventasService = VentasService();
  final UsuariosService _usuariosService = UsuariosService();
  final PdfService _pdfService = PdfService();

  final _montoController = TextEditingController();
  final _itemController = TextEditingController();
  final _cantidadController = TextEditingController();
  final _tipoProductoController = TextEditingController();
  final _destinatarioController = TextEditingController();
  final _remitenteController = TextEditingController();
  final _numeroOperacionController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  // Controladores para múltiples artículos (cuando cantidad > 1)
  final List<TextEditingController> _multiTipoControllers = [];
  final List<TextEditingController> _multiPrecioControllers = [];

  // FocusNodes para navegación con Enter
  final _destinoFocusNode = FocusNode();
  final _itemFocusNode = FocusNode();
  final _cantidadFocusNode = FocusNode();
  final _tipoProductoFocusNode = FocusNode();
  final _montoFocusNode = FocusNode();
  final _destinatarioFocusNode = FocusNode();
  final _remitenteFocusNode = FocusNode();
  final _metodoPagoFocusNode = FocusNode();
  final _numeroOperacionFocusNode = FocusNode();

  String _metodoPago = 'efectivo';
  String _destino = 'coyhaique';
  String _sucursalUsuario = 'coyhaique';
  bool _isLoading = false;
  double _totalHoy = 0.0;
  int _ventasHoy = 0;
  String _proximoNumero = 'COY-000001';
  bool _autocompletarItem = true;
  bool _destinoBloqueado = false;
  bool _destinoFijadoPorSucursal = false;
  int _contadorItemDia = 0;
  bool _autoincrementOperacion = false;
  int _contadorOperacionDia = 0;

  // Ticket preview
  Timer? _clockTimer;
  DateTime _ahora = DateTime.now();
  String _usuarioNombreActual = '';

  // Entry animation for the ticket panel
  late final AnimationController _entryCtrl;
  late final Animation<Offset> _slideAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _cargarTotales();

    // Rebuild ticket on each keystroke
    for (final c in [
      _montoController,
      _itemController,
      _cantidadController,
      _tipoProductoController,
      _destinatarioController,
      _remitenteController,
      _numeroOperacionController,
    ]) {
      c.addListener(_rebuildTicket);
    }

    // Sincronizar artículos cuando cambia la cantidad
    _cantidadController.addListener(_onCantidadChange);

    // Live clock
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _ahora = DateTime.now());
    });

    // Ticket slide-in from right
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0.18, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));
    _fadeAnim = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeIn);
    _entryCtrl.forward();
  }

  void _rebuildTicket() {
    if (mounted) setState(() {});
  }

  // ── Multi-article management ─────────────────────────────────────────────────

  void _onCantidadChange() {
    final n = int.tryParse(_cantidadController.text) ?? 1;
    _sincronizarMultiArticulos(n);
  }

  void _sincronizarMultiArticulos(int n) {
    // Nunca crear más de 10 filas
    if (n > 10) n = 10;

    if (n <= 1) {
      if (_multiTipoControllers.isEmpty) return;
      for (final c in _multiTipoControllers) {
        c.removeListener(_rebuildTicket);
        c.dispose();
      }
      for (final c in _multiPrecioControllers) {
        c.removeListener(_rebuildTicket);
        c.dispose();
      }
      if (mounted) {
        setState(() {
          _multiTipoControllers.clear();
          _multiPrecioControllers.clear();
        });
      }
      return;
    }

    // Agregar controladores hasta alcanzar n
    while (_multiTipoControllers.length < n) {
      final tc = TextEditingController()..addListener(_rebuildTicket);
      final pc = TextEditingController()..addListener(_rebuildTicket);
      _multiTipoControllers.add(tc);
      _multiPrecioControllers.add(pc);
    }
    // Eliminar los sobrantes
    while (_multiTipoControllers.length > n) {
      _multiTipoControllers.last.removeListener(_rebuildTicket);
      _multiTipoControllers.last.dispose();
      _multiPrecioControllers.last.removeListener(_rebuildTicket);
      _multiPrecioControllers.last.dispose();
      _multiTipoControllers.removeLast();
      _multiPrecioControllers.removeLast();
    }

    if (mounted) setState(() {});
  }

  // ── Computed values ──────────────────────────────────────────────────────────

  int get _cantidadParsed => int.tryParse(_cantidadController.text) ?? 1;

  double get _montoCalculado {
    if (_cantidadParsed > 1 && _multiPrecioControllers.isNotEmpty) {
      return _multiPrecioControllers.fold(
          0.0, (sum, c) => sum + (double.tryParse(c.text) ?? 0));
    }
    return double.tryParse(_montoController.text) ?? 0;
  }

  bool get _formularioCompleto {
    final n = _cantidadParsed;
    final base = _itemController.text.isNotEmpty &&
        _cantidadController.text.isNotEmpty &&
        _destinatarioController.text.isNotEmpty &&
        _remitenteController.text.isNotEmpty;
    if (!base) return false;
    if (n > 1) {
      return _multiTipoControllers.length == n &&
          _multiTipoControllers.every((c) => c.text.isNotEmpty) &&
          _multiPrecioControllers.every(
              (c) => c.text.isNotEmpty && (double.tryParse(c.text) ?? 0) > 0);
    }
    return _tipoProductoController.text.isNotEmpty &&
        _montoController.text.isNotEmpty;
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _entryCtrl.dispose();
    for (final c in [
      _montoController,
      _itemController,
      _cantidadController,
      _tipoProductoController,
      _destinatarioController,
      _remitenteController,
      _numeroOperacionController,
    ]) {
      c.dispose();
    }
    for (final c in _multiTipoControllers) {
      c.removeListener(_rebuildTicket);
      c.dispose();
    }
    for (final c in _multiPrecioControllers) {
      c.removeListener(_rebuildTicket);
      c.dispose();
    }
    _destinoFocusNode.dispose();
    _itemFocusNode.dispose();
    _cantidadFocusNode.dispose();
    _tipoProductoFocusNode.dispose();
    _montoFocusNode.dispose();
    _destinatarioFocusNode.dispose();
    _remitenteFocusNode.dispose();
    _metodoPagoFocusNode.dispose();
    _numeroOperacionFocusNode.dispose();
    super.dispose();
  }

  // ── Business logic ───────────────────────────────────────────────────────────

  Future<void> _cargarProximoNumero() async {
    final numero =
        await _ventasService.peekSiguienteNumeroBoleta(_sucursalUsuario);
    if (mounted) setState(() => _proximoNumero = numero);
  }

  Future<void> _cargarTotales() async {
    final userFuture = _usuariosService.obtenerUsuarioActual();
    final adminFuture = _usuariosService.esUsuarioAdmin();
    final sucursalFuture = _usuariosService.obtenerSucursalUsuarioActual();
    final usuarioActual = await userFuture;
    final esAdmin = await adminFuture;
    final sucursal = await sucursalFuture;

    final ventasHoy = esAdmin
        ? await _ventasService.obtenerVentasHoy()
        : await _ventasService.obtenerVentasHoyPorUsuario(
            usuarioActual?.id ?? '');
    final total = ventasHoy.fold<double>(0.0, (sum, v) => sum + v.monto);

    setState(() {
      _totalHoy = total;
      _ventasHoy = ventasHoy.length;
      _contadorItemDia = ventasHoy.length;
      _contadorOperacionDia = ventasHoy.length;
      _usuarioNombreActual = usuarioActual?.nombre ?? 'Administrador';
      _sucursalUsuario = sucursal.isNotEmpty ? sucursal : 'coyhaique';
      if (_autocompletarItem) {
        _itemController.text = (_contadorItemDia + 1).toString();
      }
      if (_autoincrementOperacion) {
        _numeroOperacionController.text =
            (_contadorOperacionDia + 1).toString();
      }
      if (!esAdmin) {
        // Para usuarios de sucursal, los envíos deben ir hacia la sucursal
        // opuesta. Si el usuario pertenece a 'aysen' debe enviar a
        // 'coyhaique' y viceversa.
        _destino = sucursal == 'aysen' ? 'coyhaique' : 'aysen';
        _destinoFijadoPorSucursal = true;
        _destinoBloqueado = false;
      }
    });
    await _cargarProximoNumero();
  }

  void _mostrarResumenVenta() {
    final n = _cantidadParsed;
    final origen = _destino == 'aysen' ? 'Coyhaique' : 'Aysén';
    final destinoTexto = _destino == 'aysen' ? 'Aysén' : 'Coyhaique';
    final formatoPrecio =
        NumberFormat('#,##0', 'es_CL');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Resumen de Venta'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(origen,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.arrow_forward, size: 20),
                  ),
                  Text(destinoTexto,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              const Divider(height: 24),
              _buildResumenItem(
                  'Item', '${_itemController.text}/${_cantidadController.text}'),
              if (n > 1) ...[
                const SizedBox(height: 8),
                const Text('Artículos:',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                for (int i = 0; i < _multiTipoControllers.length; i++)
                  _buildResumenItem(
                    'Art. ${i + 1}',
                    '${_multiTipoControllers[i].text}  —  \$${formatoPrecio.format(double.tryParse(_multiPrecioControllers[i].text) ?? 0)}',
                  ),
                const Divider(height: 16),
                _buildResumenItem(
                  'Total',
                  '\$${formatoPrecio.format(_montoCalculado)}',
                ),
              ] else ...[
                _buildResumenItem('Tipo', _tipoProductoController.text),
                _buildResumenItem('Valor', '\$ ${_montoController.text}'),
              ],
              _buildResumenItem('Destinatario', _destinatarioController.text),
              _buildResumenItem('Remitente', _remitenteController.text),
              _buildResumenItem('Método de pago',
                  _metodoPago == 'efectivo' ? 'Efectivo' : 'Tarjeta'),
              if (_metodoPago == 'tarjeta')
                _buildResumenItem(
                    'N° Operación', _numeroOperacionController.text),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _registrarVenta();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
  }

  Widget _buildResumenItem(String label, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text('$label:',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          Expanded(child: Text(valor)),
        ],
      ),
    );
  }

  Future<void> _registrarVenta() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final messenger = ScaffoldMessenger.of(context);
    final focusScope = FocusScope.of(context);

    try {
      final n = _cantidadParsed;

      // Determinar monto, tipo y artículos según modo
      double monto;
      String tipoProducto;
      List<Map<String, dynamic>>? tiposArticulos;

      if (n > 1) {
        monto = _montoCalculado;
        tiposArticulos = List.generate(_multiTipoControllers.length, (i) => {
          'tipo': _multiTipoControllers[i].text.trim(),
          'precio': double.tryParse(_multiPrecioControllers[i].text.trim()) ?? 0.0,
        });
        tipoProducto =
            tiposArticulos.isNotEmpty ? tiposArticulos.first['tipo'] as String : '';
      } else {
        monto = double.parse(_montoController.text.trim());
        tipoProducto = _tipoProductoController.text.trim();
        tiposArticulos = null;
      }

      final numeroBoletaFuture =
          _ventasService.obtenerSiguienteNumeroBoleta(_sucursalUsuario);
      final usuarioFuture = _usuariosService.obtenerUsuarioActual();
      final numeroBoleta = await numeroBoletaFuture;
      final usuarioActual = await usuarioFuture;
      final usuarioId = usuarioActual?.id ?? 'admin';
      final usuarioNombre = usuarioActual?.nombre ?? 'Administrador';

      final venta = Venta(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        numeroBoleta: numeroBoleta,
        monto: monto,
        metodoPago: _metodoPago,
        descripcion: null,
        fecha: DateTime.now(),
        destino: _destino,
        item: _itemController.text.trim(),
        cantidad: _cantidadController.text.trim(),
        tipoProducto: tipoProducto,
        tiposArticulos: tiposArticulos,
        destinatario: _destinatarioController.text.trim(),
        remitente: _remitenteController.text.trim(),
        usuarioId: usuarioId,
        usuarioNombre: usuarioNombre,
        numeroOperacion: _numeroOperacionController.text.trim().isNotEmpty
            ? _numeroOperacionController.text.trim()
            : null,
        tipoVenta: 'venta',
      );

      final resultado = await _ventasService.guardarVenta(venta);

      if (resultado && mounted) {
        _montoController.clear();
        _cantidadController.clear(); // dispara _onCantidadChange → limpia multi
        _tipoProductoController.clear();
        _destinatarioController.clear();
        _remitenteController.clear();
        _numeroOperacionController.clear();
        setState(() {
          _metodoPago = 'efectivo';
          if (!_destinoBloqueado && !_destinoFijadoPorSucursal) {
            _destino = 'coyhaique';
          }
        });

        await _cargarTotales();

        messenger.showSnackBar(
          SnackBar(
            content: Text(
                'Venta #$numeroBoleta registrada: \$${monto.toStringAsFixed(0)}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        try {
          await _pdfService.generarPdfVenta(venta);
        } catch (e) {
          messenger.showSnackBar(
            SnackBar(
              content: Text('Advertencia: Error al generar PDF - $e'),
              backgroundColor: Colors.orange,
            ),
          );
        }

        focusScope.requestFocus(FocusNode());

        if (_autoincrementOperacion) {
          setState(() {
            _contadorOperacionDia += 1;
            _numeroOperacionController.text =
                (_contadorOperacionDia + 1).toString();
          });
        }
      } else if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Error al registrar la venta'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final formatoMoneda = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left: form
                  Expanded(flex: 5, child: _buildFormPanel()),
                  const SizedBox(width: 20),
                  // Right: ticket preview
                  Expanded(
                    flex: 4,
                    child: SlideTransition(
                      position: _slideAnim,
                      child: FadeTransition(
                        opacity: _fadeAnim,
                        child: _buildTicketPanel(formatoMoneda),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Left panel ────────────────────────────────────────────────────────────

  Widget _buildFormPanel() {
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
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
            decoration: const BoxDecoration(
              color: _navy,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: const Row(
              children: [
                Icon(Icons.edit_note, color: Colors.white, size: 22),
                SizedBox(width: 10),
                Text(
                  'Registrar Envío',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),

          // Scrollable form body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildDestinoSection(),
                    const SizedBox(height: 14),
                    _buildItemCantidadSection(),
                    const SizedBox(height: 14),
                    _buildProductoSection(),
                    const SizedBox(height: 14),
                    _buildTextField(
                      controller: _destinatarioController,
                      focusNode: _destinatarioFocusNode,
                      label: 'Destinatario *',
                      icon: Icons.person,
                      onSubmit: () => _remitenteFocusNode.requestFocus(),
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Ingresa el destinatario'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    _buildTextField(
                      controller: _remitenteController,
                      focusNode: _remitenteFocusNode,
                      label: 'Remitente *',
                      icon: Icons.person_outline,
                      onSubmit: () => _metodoPagoFocusNode.requestFocus(),
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Ingresa el remitente'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    _buildMetodoPagoSection(),
                    const SizedBox(height: 14),
                    _buildNumeroOperacionSection(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),

          // Sticky submit button
          Container(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 18),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(20)),
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isLoading
                    ? null
                    : () {
                        if (_formKey.currentState!.validate()) {
                          _mostrarResumenVenta();
                        }
                      },
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline),
                label: Text(
                  _isLoading ? 'Registrando...' : 'Registrar Venta',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navy,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Form sub-sections ─────────────────────────────────────────────────────

  Widget _buildDestinoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Destino *',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.blueGrey.shade700,
              ),
            ),
            const SizedBox(width: 8),
            if (_destinoFijadoPorSucursal)
              _StatusBadge(
                icon: Icons.location_city,
                label: 'Fijado por sucursal',
                color: Colors.deepPurple,
              )
            else if (_destinoBloqueado)
              _StatusBadge(
                icon: Icons.lock,
                label: 'Bloqueado',
                color: Colors.orange,
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onDoubleTap: _destinoFijadoPorSucursal
                    ? null
                    : () => setState(() {
                          _destinoBloqueado = !_destinoBloqueado;
                          _destino = 'aysen';
                        }),
                child: _DestinoButton(
                  label: 'Aysén',
                  selected: _destino == 'aysen',
                  disabled: _destinoBloqueado || _destinoFijadoPorSucursal,
                  onTap: () {
                    setState(() => _destino = 'aysen');
                    _itemFocusNode.requestFocus();
                  },
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onDoubleTap: _destinoFijadoPorSucursal
                    ? null
                    : () => setState(() {
                          _destinoBloqueado = !_destinoBloqueado;
                          _destino = 'coyhaique';
                        }),
                child: _DestinoButton(
                  label: 'Coyhaique',
                  selected: _destino == 'coyhaique',
                  disabled: _destinoBloqueado || _destinoFijadoPorSucursal,
                  onTap: () {
                    setState(() => _destino = 'coyhaique');
                    _itemFocusNode.requestFocus();
                  },
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildItemCantidadSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Transform.scale(
              scale: 0.85,
              child: Checkbox(
                value: _autocompletarItem,
                onChanged: (v) => setState(() {
                  _autocompletarItem = v ?? true;
                  if (_autocompletarItem) {
                    _itemController.text = (_contadorItemDia + 1).toString();
                  } else {
                    _itemController.clear();
                  }
                }),
              ),
            ),
            Text(
              'Autocompletar Item',
              style:
                  TextStyle(fontSize: 12, color: Colors.blueGrey.shade600),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _itemController,
                focusNode: _itemFocusNode,
                enabled: !_autocompletarItem,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Item *',
                  hintText: '00',
                  prefixIcon: const Icon(Icons.numbers, size: 18),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: _autocompletarItem
                      ? Colors.grey.shade200
                      : Colors.grey.shade50,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 14),
                ),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Requerido' : null,
                onFieldSubmitted: (_) => _cantidadFocusNode.requestFocus(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _cantidadController,
                focusNode: _cantidadFocusNode,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  _MaxValueFormatter(10),
                ],
                decoration: InputDecoration(
                  labelText: 'Cantidad *',
                  hintText: '00',
                  prefixIcon: const Icon(Icons.numbers, size: 18),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 14),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Requerido';
                  final n = int.tryParse(v);
                  if (n == null || n < 1) return 'Mínimo 1';
                  if (n > 10) return 'Máximo 10';
                  return null;
                },
                onFieldSubmitted: (_) {
                  if (_cantidadController.text.isEmpty) {
                    _cantidadController.text = '1';
                  }
                  _tipoProductoFocusNode.requestFocus();
                },
                onTap: () {
                  if (_cantidadController.text == '1') {
                    _cantidadController.clear();
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Sección de tipo de producto: simple (cantidad==1) o multi-artículo (cantidad>1)
  Widget _buildProductoSection() {
    final n = _cantidadParsed;
    if (n > 1) {
      return _buildMultiArticulosSection(n);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildTextField(
          controller: _tipoProductoController,
          focusNode: _tipoProductoFocusNode,
          label: 'Tipo de Producto *',
          icon: Icons.category,
          onSubmit: () => _montoFocusNode.requestFocus(),
          validator: (v) =>
              (v == null || v.isEmpty) ? 'Ingresa el tipo de producto' : null,
        ),
        const SizedBox(height: 14),
        _buildTextField(
          controller: _montoController,
          focusNode: _montoFocusNode,
          label: 'Valor *',
          icon: Icons.attach_money,
          prefixText: '\$ ',
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
          onSubmit: () => _destinatarioFocusNode.requestFocus(),
          validator: (v) {
            if (v == null || v.isEmpty) return 'Ingresa el valor';
            final m = double.tryParse(v);
            if (m == null || m <= 0) return 'Valor inválido';
            return null;
          },
        ),
      ],
    );
  }

  /// Lista de artículos con tipo + precio para cada paquete cuando cantidad > 1
  Widget _buildMultiArticulosSection(int n) {
    // Validar que los controladores estén sincronizados
    if (_multiTipoControllers.length != n) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.inventory_2_outlined,
                size: 16, color: Colors.blueGrey.shade700),
            const SizedBox(width: 6),
            Text(
              'Artículos ($n paquetes)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.blueGrey.shade700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...List.generate(n, (i) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _buildArticuloRow(i),
          );
        }),
        const SizedBox(height: 4),
        _buildTotalComputado(),
      ],
    );
  }

  /// Fila de un artículo: número de paquete + tipo + precio + botón copiar de arriba
  Widget _buildArticuloRow(int index) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Número de paquete
        Container(
          width: 26,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _navy.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Text(
            '${index + 1}',
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: _navy),
          ),
        ),
        const SizedBox(width: 6),
        // Campo tipo de artículo
        Expanded(
          flex: 3,
          child: TextFormField(
            controller: _multiTipoControllers[index],
            decoration: InputDecoration(
              labelText: 'Artículo ${index + 1}',
              hintText: 'Ej: Caja, Sobre...',
              prefixIcon: const Icon(Icons.category_outlined, size: 16),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              filled: true,
              fillColor: Colors.grey.shade50,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            ),
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Requerido' : null,
          ),
        ),
        const SizedBox(width: 6),
        // Campo precio
        Expanded(
          flex: 2,
          child: TextFormField(
            controller: _multiPrecioControllers[index],
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Precio',
              prefixText: '\$ ',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              filled: true,
              fillColor: Colors.grey.shade50,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Requerido';
              if ((double.tryParse(v) ?? 0) <= 0) return 'Inválido';
              return null;
            },
          ),
        ),
        // Botón copiar del artículo anterior (solo desde índice 1)
        if (index > 0) ...[
          const SizedBox(width: 4),
          SizedBox(
            width: 36,
            height: 42,
            child: IconButton(
              icon: const Icon(Icons.content_copy_outlined, size: 16),
              tooltip: 'Copiar tipo y precio del artículo anterior',
              color: Colors.blueGrey.shade500,
              padding: EdgeInsets.zero,
              onPressed: () => setState(() {
                final prevTipo = _multiTipoControllers[index - 1].text;
                final prevPrecio = _multiPrecioControllers[index - 1].text;
                _multiTipoControllers[index].text = prevTipo;
                _multiPrecioControllers[index].text = prevPrecio;
                _multiTipoControllers[index].selection =
                    TextSelection.collapsed(offset: prevTipo.length);
                _multiPrecioControllers[index].selection =
                    TextSelection.collapsed(offset: prevPrecio.length);
              }),
            ),
          ),
        ] else
          const SizedBox(width: 40),
      ],
    );
  }

  /// Muestra el total calculado sumando todos los subtotales
  Widget _buildTotalComputado() {
    final total = _montoCalculado;
    final formatted =
        '\$${NumberFormat('#,##0', 'es_CL').format(total)}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _navy.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _navy.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Total calculado:',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.blueGrey.shade800,
            ),
          ),
          Text(
            formatted,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: _navy,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required IconData icon,
    String? prefixText,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    VoidCallback? onSubmit,
  }) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixText: prefixText,
        prefixIcon: Icon(icon, size: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      validator: validator,
      onFieldSubmitted: (_) => onSubmit?.call(),
    );
  }

  Widget _buildMetodoPagoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Método de Pago *',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.blueGrey.shade700,
          ),
        ),
        const SizedBox(height: 8),
        Focus(
          focusNode: _metodoPagoFocusNode,
          onKeyEvent: (node, event) {
            if (event.logicalKey.keyLabel == 'Enter') {
              if (_metodoPago == 'efectivo') {
                _mostrarResumenVenta();
              } else {
                _numeroOperacionFocusNode.requestFocus();
              }
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: Row(
            children: [
              Expanded(
                child: _MetodoPagoButton(
                  label: 'Efectivo',
                  icon: Icons.money,
                  selected: _metodoPago == 'efectivo',
                  color: Colors.green,
                  onTap: () => setState(() => _metodoPago = 'efectivo'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetodoPagoButton(
                  label: 'Tarjeta',
                  icon: Icons.credit_card,
                  selected: _metodoPago == 'tarjeta',
                  color: Colors.blue,
                  onTap: () => setState(() => _metodoPago = 'tarjeta'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNumeroOperacionSection() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextFormField(
            controller: _numeroOperacionController,
            focusNode: _numeroOperacionFocusNode,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'N° Operación',
              hintText: 'Número de operación',
              prefixIcon:
                  const Icon(Icons.confirmation_number, size: 18),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: Colors.grey.shade50,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 14),
            ),
            validator: (v) {
              if (_metodoPago == 'tarjeta' && (v == null || v.isEmpty)) {
                return 'Requerido para tarjeta';
              }
              return null;
            },
            onFieldSubmitted: (_) => _mostrarResumenVenta(),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          children: [
            const SizedBox(height: 6),
            Row(
              children: [
                Transform.scale(
                  scale: 0.85,
                  child: Checkbox(
                    value: _autoincrementOperacion,
                    onChanged: (v) => setState(() {
                      _autoincrementOperacion = v ?? false;
                      if (_autoincrementOperacion) {
                        _numeroOperacionController.text =
                            (_contadorOperacionDia + 1).toString();
                      }
                    }),
                  ),
                ),
                Text(
                  'Auto',
                  style: TextStyle(
                      fontSize: 11, color: Colors.blueGrey.shade500),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  // ── Right panel ───────────────────────────────────────────────────────────

  Widget _buildTicketPanel(NumberFormat formatoMoneda) {
    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm', 'es_CL');
    final completo = _formularioCompleto;
    final n = _cantidadParsed;
    final montoParaTicket =
        n > 1 ? _montoCalculado.toStringAsFixed(0) : _montoController.text;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Panel header
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
            decoration: BoxDecoration(
              color: completo
                  ? const Color(0xFF2E7D6E)
                  : Colors.blueGrey.shade700,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Icon(
                    completo
                        ? Icons.task_alt
                        : Icons.receipt_long_outlined,
                    key: ValueKey(completo),
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    completo ? 'Ticket listo' : 'Vista previa del ticket',
                    key: ValueKey(completo),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                const Spacer(),
                if (completo)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'COMPLETO',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Centered ticket paper
          Expanded(
            child: SingleChildScrollView(
              padding:
                  const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
              child: _TicketPreview(
                numeroBoleta: _proximoNumero,
                destino: _destino,
                item: _itemController.text,
                cantidad: _cantidadController.text,
                tipoProducto: _tipoProductoController.text,
                monto: montoParaTicket,
                destinatario: _destinatarioController.text,
                remitente: _remitenteController.text,
                metodoPago: _metodoPago,
                numeroOperacion: _numeroOperacionController.text,
                vendedor: _usuarioNombreActual,
                ahora: _ahora,
                formularioCompleto: completo,
                formatoMoneda: formatoMoneda,
                formatoFecha: formatoFecha,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Ticket Preview ─────────────────────────────────────────────────────────────

class _TicketPreview extends StatelessWidget {
  const _TicketPreview({
    required this.numeroBoleta,
    required this.destino,
    required this.item,
    required this.cantidad,
    required this.tipoProducto,
    required this.monto,
    required this.destinatario,
    required this.remitente,
    required this.metodoPago,
    required this.numeroOperacion,
    required this.vendedor,
    required this.ahora,
    required this.formularioCompleto,
    required this.formatoMoneda,
    required this.formatoFecha,
  });

  final String numeroBoleta;
  final String destino;
  final String item;
  final String cantidad;
  final String tipoProducto;
  final String monto;
  final String destinatario;
  final String remitente;
  final String metodoPago;
  final String numeroOperacion;
  final String vendedor;
  final DateTime ahora;
  final bool formularioCompleto;
  final NumberFormat formatoMoneda;
  final DateFormat formatoFecha;

  String get _destinoLegible =>
      destino == 'aysen' ? 'Aysén' : 'Coyhaique';

  String _formatMonto() {
    if (monto.isEmpty) return '—';
    final v = double.tryParse(monto);
    if (v == null) return '—';
    return '\$${NumberFormat('#,##0', 'es_CL').format(v)}';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      decoration: BoxDecoration(
        color: const Color(0xFFFDFCF8),
        borderRadius: BorderRadius.circular(3),
        boxShadow: [
          BoxShadow(
            color: Colors.black
                .withValues(alpha: formularioCompleto ? 0.22 : 0.13),
            blurRadius: formularioCompleto ? 28 : 14,
            spreadRadius: formularioCompleto ? 3 : 0,
            offset: const Offset(0, 6),
          ),
        ],
        border: formularioCompleto
            ? Border.all(color: Colors.green.shade300, width: 1.5)
            : Border.all(color: Colors.grey.shade200, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Perforated top
          const _PerforatedEdge(),

          // Content
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header: Logo + Destino (izq) | N° Transacción (der) ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Image.asset(
                          'assets/logo/suraycargo.png',
                          height: 32,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Text(
                            'SURAY\nCARGO',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              height: 1.1,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Container(
                            key: ValueKey(destino),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: Colors.black, width: 1.5),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Text(
                              'Destino: $_destinoLegible',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      margin: const EdgeInsets.only(right: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        border:
                            Border.all(color: Colors.black, width: 1.5),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text(
                            'RUT: 76.334.380-4',
                            style: TextStyle(
                              fontSize: 7.5,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'N° Transacción',
                            style: TextStyle(
                                fontSize: 7, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            numeroBoleta,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                const _ThermalDivider(),
                const SizedBox(height: 8),

                // ── Fields ─────────────────────────────────────────────
                _AnimatedTicketField(
                  label: 'Fecha:',
                  value: formatoFecha.format(ahora),
                  alwaysFilled: true,
                ),
                const SizedBox(height: 5),
                _AnimatedTicketField(
                  label: 'Item:',
                  value: item.isNotEmpty && cantidad.isNotEmpty
                      ? '$item / $cantidad'
                      : item,
                ),
                const SizedBox(height: 5),
                _AnimatedTicketField(
                    label: 'Destinatario:', value: destinatario),
                const SizedBox(height: 5),
                _AnimatedTicketField(
                    label: 'Remitente:', value: remitente),
                const SizedBox(height: 8),

                const _ThermalDivider(),
                const SizedBox(height: 8),

                _AnimatedTicketField(
                  label: 'Vendedor:',
                  value: vendedor.isNotEmpty ? vendedor : 'Administrador',
                  alwaysFilled: true,
                ),
                const SizedBox(height: 5),

                _AnimatedTicketField(
                  label: 'Valor:',
                  value: _formatMonto(),
                  bold: true,
                ),
                const SizedBox(height: 12),
                const _ThermalDivider(),
              ],
            ),
          ),

          // Perforated bottom
          const _PerforatedEdge(),
        ],
      ),
    );
  }
}

// ── Ticket field with animated value ──────────────────────────────────────────

class _AnimatedTicketField extends StatelessWidget {
  const _AnimatedTicketField({
    required this.label,
    required this.value,
    this.alwaysFilled = false,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool alwaysFilled;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final isEmpty = value.isEmpty && !alwaysFilled;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 86,
          child: Text(
            label,
            style: const TextStyle(
                fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.15, 0),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                    parent: anim, curve: Curves.easeOut)),
                child: child,
              ),
            ),
            child: Text(
              isEmpty ? '—' : value,
              key: ValueKey(value),
              style: TextStyle(
                fontSize: 10,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                color: isEmpty ? Colors.grey.shade300 : Colors.black87,
                fontStyle:
                    isEmpty ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Thermal paper perforated edge ─────────────────────────────────────────────

class _PerforatedEdge extends StatelessWidget {
  const _PerforatedEdge();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 14,
      child: CustomPaint(
        painter: _PerforatedPainter(),
        size: Size.infinite,
      ),
    );
  }
}

class _PerforatedPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFFEEEEEE);
    final holePaint = Paint()
      ..color = const Color(0xFFF4F6FB)
      ..style = PaintingStyle.fill;

    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    const r = 5.5;
    const gap = r * 2.8;
    double x = r;
    final y = size.height / 2;

    while (x < size.width) {
      canvas.drawCircle(Offset(x, y), r, holePaint);
      x += gap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Dashed thermal divider ────────────────────────────────────────────────────

class _ThermalDivider extends StatelessWidget {
  const _ThermalDivider();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1,
      child: CustomPaint(
        painter: _DashedLinePainter(),
        size: const Size(double.infinity, 1),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.shade400
      ..strokeWidth = 1;
    double x = 0;
    const dashW = 5.0;
    const gapW = 3.5;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dashW, 0), paint);
      x += dashW + gapW;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Destino button ────────────────────────────────────────────────────────────

class _DestinoButton extends StatelessWidget {
  const _DestinoButton({
    required this.label,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: disabled ? null : onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        backgroundColor: selected ? Colors.purple : null,
        foregroundColor: selected ? Colors.white : Colors.purple,
        side: BorderSide(color: Colors.purple.shade300, width: 2),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
      ),
    );
  }
}

// ── Método de pago button ─────────────────────────────────────────────────────

class _MetodoPagoButton extends StatelessWidget {
  const _MetodoPagoButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: selected ? Colors.white : color, size: 18),
      label: Text(label,
          style: TextStyle(color: selected ? Colors.white : color)),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        backgroundColor: selected ? color : null,
        side: BorderSide(color: color, width: 2),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

// ── Status badge ──────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = color is MaterialColor
        ? (color as MaterialColor).shade600
        : color;
    final bg = color is MaterialColor
        ? (color as MaterialColor).shade50
        : color.withValues(alpha: 0.08);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: c.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: c),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: c,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

/// Formatter que limita el valor numérico introducido a un máximo entero.
class _MaxValueFormatter extends TextInputFormatter {
  final int max;
  _MaxValueFormatter(this.max);

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;
    // Solo aceptar dígitos (el TextField ya aplica FilteringTextInputFormatter.digitsOnly,
    // pero verificamos aquí por seguridad).
    if (!RegExp(r'^\d+$').hasMatch(text)) return oldValue;
    try {
      final n = int.parse(text);
      if (n > max) {
        final capped = max.toString();
        return TextEditingValue(
          text: capped,
          selection: TextSelection.collapsed(offset: capped.length),
        );
      }
      return newValue;
    } catch (_) {
      return oldValue;
    }
  }
}

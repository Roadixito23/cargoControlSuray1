import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/venta.dart';
import '../services/ventas_service.dart';
import '../services/usuarios_service.dart';
import '../services/pdf_service.dart';

class VentaPage extends StatefulWidget {
  const VentaPage({super.key});

  @override
  State<VentaPage> createState() => VentaPageState();
}

class VentaPageState extends State<VentaPage> {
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
  bool _isLoading = false;
  double _totalHoy = 0.0;
  int _ventasHoy = 0;
  String _proximoNumero = '000001';
  bool _autocompletarItem = true;
  bool _destinoBloqueado = false;
  int _contadorItemDia = 0;

  @override
  void initState() {
    super.initState();
    _cargarTotales();
    _cargarProximoNumero();
  }

  @override
  void dispose() {
    _montoController.dispose();
    _itemController.dispose();
    _cantidadController.dispose();
    _tipoProductoController.dispose();
    _destinatarioController.dispose();
    _remitenteController.dispose();
    _numeroOperacionController.dispose();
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

  Future<void> _cargarProximoNumero() async {
    final numero = await _ventasService.obtenerSiguienteNumeroBoleta();
    setState(() {
      _proximoNumero = numero;
    });
  }

  Future<void> _cargarTotales() async {
    // Obtener información del usuario actual
    final usuarioActual = await _usuariosService.obtenerUsuarioActual();
    final esAdmin = await _usuariosService.esUsuarioAdmin();

    // Si es admin, mostrar todas las ventas, si no, solo las suyas
    final total = esAdmin
        ? await _ventasService.calcularTotalVentasHoy()
        : await _ventasService.calcularTotalVentasHoyPorUsuario(
            usuarioActual?.id ?? '',
          );

    final ventas = esAdmin
        ? await _ventasService.obtenerVentasHoy()
        : await _ventasService.obtenerVentasHoyPorUsuario(
            usuarioActual?.id ?? '',
          );

    setState(() {
      _totalHoy = total;
      _ventasHoy = ventas.length;
      _contadorItemDia = ventas.length;
      // Autocompletar item si está activado
      if (_autocompletarItem) {
        _itemController.text = (_contadorItemDia + 1).toString();
      }
    });
  }

  /// Método para rellenar datos de prueba y mostrar resumen (debug)
  void rellenarDatosDebug() {
    setState(() {
      _destino = 'aysen';
      _itemController.text = '1';
      _cantidadController.text = '2';
      _tipoProductoController.text = 'Caja';
      _montoController.text = '5000';
      _destinatarioController.text = 'Juan Pérez';
      _remitenteController.text = 'María González';
      _metodoPago = 'efectivo';
    });

    // Mostrar el resumen de venta después de rellenar
    Future.delayed(const Duration(milliseconds: 100), () {
      _mostrarResumenVenta();
    });
  }

  void _mostrarResumenVenta() {
    final origen = _destino == 'aysen' ? 'Coyhaique' : 'Aysén';
    final destinoTexto = _destino == 'aysen' ? 'Aysén' : 'Coyhaique';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Resumen de Venta'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Origen -> Destino
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    origen,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.arrow_forward, size: 20),
                  ),
                  Text(
                    destinoTexto,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              _buildResumenItem(
                'Item',
                '${_itemController.text}/${_cantidadController.text}',
              ),
              _buildResumenItem('Tipo', _tipoProductoController.text),
              _buildResumenItem('Valor', '\$ ${_montoController.text}'),
              _buildResumenItem('Destinatario', _destinatarioController.text),
              _buildResumenItem('Remitente', _remitenteController.text),
              _buildResumenItem(
                'Método de pago',
                _metodoPago == 'efectivo' ? 'Efectivo' : 'Tarjeta',
              ),
              if (_metodoPago == 'tarjeta')
                _buildResumenItem(
                  'N° Operación',
                  _numeroOperacionController.text,
                ),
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
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(valor)),
        ],
      ),
    );
  }

  Future<void> _registrarVenta() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final monto = double.parse(_montoController.text.trim());
      final item = _itemController.text.trim();
      final cantidad = _cantidadController.text.trim();
      final tipoProducto = _tipoProductoController.text.trim();
      final destinatario = _destinatarioController.text.trim();
      final remitente = _remitenteController.text.trim();

      // Obtener el siguiente número de boleta
      final numeroBoleta = await _ventasService.obtenerSiguienteNumeroBoleta();

      // Obtener información del usuario actual
      final usuarioActual = await _usuariosService.obtenerUsuarioActual();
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
        item: item,
        cantidad: cantidad,
        tipoProducto: tipoProducto,
        destinatario: destinatario,
        remitente: remitente,
        usuarioId: usuarioId,
        usuarioNombre: usuarioNombre,
        numeroOperacion: _metodoPago == 'tarjeta'
            ? _numeroOperacionController.text.trim()
            : null,
      );

      final resultado = await _ventasService.guardarVenta(venta);

      if (resultado && mounted) {
        // Limpiar campos
        _montoController.clear();
        _cantidadController.clear();
        _tipoProductoController.clear();
        _destinatarioController.clear();
        _remitenteController.clear();
        _numeroOperacionController.clear();
        setState(() {
          _metodoPago = 'efectivo';
          if (!_destinoBloqueado) {
            _destino = 'coyhaique';
          }
        });

        // Actualizar totales y próximo número
        await _cargarTotales();
        await _cargarProximoNumero();

        // Mostrar mensaje de éxito con número de boleta
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Venta #$numeroBoleta registrada: \$${monto.toStringAsFixed(2)}',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        // Generar PDF automáticamente
        try {
          await _pdfService.generarPdfVenta(venta);
        } catch (e) {
          // Si hay error al generar el PDF, mostrarlo pero no bloquear
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Advertencia: Error al generar PDF - $e'),
                backgroundColor: Colors.orange,
              ),
            );
          }
        }

        // Regresar el foco al campo de destino
        FocusScope.of(context).requestFocus(FocusNode());
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al registrar la venta'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatoMoneda = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
    );

    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Tarjetas de resumen
              Row(
                children: [
                  Expanded(
                    child: Card(
                      elevation: 4,
                      color: Colors.blue.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.attach_money,
                                  color: Colors.blue.shade700,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Total Hoy',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              formatoMoneda.format(_totalHoy),
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Card(
                      elevation: 4,
                      color: Colors.green.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.receipt,
                                  color: Colors.green.shade700,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Ventas Hoy',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _ventasHoy.toString(),
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Formulario de venta
              Card(
                elevation: 6,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Registrar Nueva Venta',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade100,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.blue.shade700,
                                  width: 2,
                                ),
                              ),
                              child: Text(
                                'Transacción: $_proximoNumero',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 24),

                        // Destino
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Destino *',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (_destinoBloqueado)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade100,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.lock,
                                      size: 14,
                                      color: Colors.orange.shade700,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Bloqueado',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.orange.shade700,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onDoubleTap: () {
                                  setState(() {
                                    _destinoBloqueado = !_destinoBloqueado;
                                    _destino = 'aysen';
                                  });
                                },
                                child: OutlinedButton(
                                  onPressed: _destinoBloqueado
                                      ? null
                                      : () {
                                          setState(() {
                                            _destino = 'aysen';
                                          });
                                          _itemFocusNode.requestFocus();
                                        },
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    backgroundColor: _destino == 'aysen'
                                        ? Colors.purple
                                        : null,
                                    foregroundColor: _destino == 'aysen'
                                        ? Colors.white
                                        : Colors.purple,
                                    side: BorderSide(
                                      color: Colors.purple,
                                      width: 2,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: const Text(
                                    'Aysén',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GestureDetector(
                                onDoubleTap: () {
                                  setState(() {
                                    _destinoBloqueado = !_destinoBloqueado;
                                    _destino = 'coyhaique';
                                  });
                                },
                                child: OutlinedButton(
                                  onPressed: _destinoBloqueado
                                      ? null
                                      : () {
                                          setState(() {
                                            _destino = 'coyhaique';
                                          });
                                          _itemFocusNode.requestFocus();
                                        },
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    backgroundColor: _destino == 'coyhaique'
                                        ? Colors.purple
                                        : null,
                                    foregroundColor: _destino == 'coyhaique'
                                        ? Colors.white
                                        : Colors.purple,
                                    side: BorderSide(
                                      color: Colors.purple,
                                      width: 2,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: const Text(
                                    'Coyhaique',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Checkbox autocompletar item
                        Row(
                          children: [
                            Checkbox(
                              value: _autocompletarItem,
                              onChanged: (value) {
                                setState(() {
                                  _autocompletarItem = value ?? true;
                                  if (_autocompletarItem) {
                                    _itemController.text =
                                        (_contadorItemDia + 1).toString();
                                  } else {
                                    _itemController.clear();
                                  }
                                });
                              },
                            ),
                            const Text('Autocompletar Item'),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Campos Item y Cantidad lado a lado
                        Row(
                          children: [
                            // Campo Item
                            Expanded(
                              child: TextFormField(
                                controller: _itemController,
                                focusNode: _itemFocusNode,
                                enabled: !_autocompletarItem,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'Item *',
                                  hintText: '00',
                                  prefixIcon: const Icon(Icons.numbers),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  filled: true,
                                  fillColor: _autocompletarItem
                                      ? Colors.grey.shade200
                                      : Colors.grey.shade50,
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Ingresa el item';
                                  }
                                  return null;
                                },
                                onFieldSubmitted: (_) {
                                  _cantidadFocusNode.requestFocus();
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Campo Cantidad
                            Expanded(
                              child: TextFormField(
                                controller: _cantidadController,
                                focusNode: _cantidadFocusNode,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'Cantidad *',
                                  hintText: '00',
                                  prefixIcon: const Icon(Icons.numbers),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  filled: true,
                                  fillColor: Colors.grey.shade50,
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Ingresa cantidad';
                                  }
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
                        const SizedBox(height: 16),

                        // Campo Tipo de Producto
                        TextFormField(
                          controller: _tipoProductoController,
                          focusNode: _tipoProductoFocusNode,
                          decoration: InputDecoration(
                            labelText: 'Tipo de Producto *',
                            prefixIcon: const Icon(Icons.category),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade50,
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingresa el tipo de producto';
                            }
                            return null;
                          },
                          onFieldSubmitted: (_) {
                            _montoFocusNode.requestFocus();
                          },
                        ),
                        const SizedBox(height: 16),

                        // Campo de monto (Valor)
                        TextFormField(
                          controller: _montoController,
                          focusNode: _montoFocusNode,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Valor *',
                            prefixText: '\$ ',
                            prefixIcon: const Icon(Icons.attach_money),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade50,
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingresa el valor';
                            }
                            final monto = double.tryParse(value);
                            if (monto == null || monto <= 0) {
                              return 'Ingresa un valor válido';
                            }
                            return null;
                          },
                          onFieldSubmitted: (_) {
                            _destinatarioFocusNode.requestFocus();
                          },
                        ),
                        const SizedBox(height: 16),

                        // Campo Destinatario
                        TextFormField(
                          controller: _destinatarioController,
                          focusNode: _destinatarioFocusNode,
                          decoration: InputDecoration(
                            labelText: 'Destinatario *',
                            prefixIcon: const Icon(Icons.person),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade50,
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingresa el destinatario';
                            }
                            return null;
                          },
                          onFieldSubmitted: (_) {
                            _remitenteFocusNode.requestFocus();
                          },
                        ),
                        const SizedBox(height: 16),

                        // Campo Remitente
                        TextFormField(
                          controller: _remitenteController,
                          focusNode: _remitenteFocusNode,
                          decoration: InputDecoration(
                            labelText: 'Remitente *',
                            prefixIcon: const Icon(Icons.person_outline),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade50,
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingresa el remitente';
                            }
                            return null;
                          },
                          onFieldSubmitted: (_) {
                            _metodoPagoFocusNode.requestFocus();
                          },
                        ),
                        const SizedBox(height: 16),

                        // Método de pago
                        const Text(
                          'Método de Pago *',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),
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
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      _metodoPago = 'efectivo';
                                    });
                                  },
                                  icon: Icon(
                                    Icons.money,
                                    color: _metodoPago == 'efectivo'
                                        ? Colors.white
                                        : Colors.green,
                                  ),
                                  label: Text(
                                    'Efectivo',
                                    style: TextStyle(
                                      color: _metodoPago == 'efectivo'
                                          ? Colors.white
                                          : Colors.green,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    backgroundColor: _metodoPago == 'efectivo'
                                        ? Colors.green
                                        : null,
                                    side: BorderSide(
                                      color: Colors.green,
                                      width:
                                          _metodoPagoFocusNode.hasFocus &&
                                              _metodoPago == 'efectivo'
                                          ? 3
                                          : 2,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      _metodoPago = 'tarjeta';
                                    });
                                  },
                                  icon: Icon(
                                    Icons.credit_card,
                                    color: _metodoPago == 'tarjeta'
                                        ? Colors.white
                                        : Colors.blue,
                                  ),
                                  label: Text(
                                    'Tarjeta',
                                    style: TextStyle(
                                      color: _metodoPago == 'tarjeta'
                                          ? Colors.white
                                          : Colors.blue,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    backgroundColor: _metodoPago == 'tarjeta'
                                        ? Colors.blue
                                        : null,
                                    side: BorderSide(
                                      color: Colors.blue,
                                      width:
                                          _metodoPagoFocusNode.hasFocus &&
                                              _metodoPago == 'tarjeta'
                                          ? 3
                                          : 2,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Campo de número de operación (solo si es tarjeta)
                        if (_metodoPago == 'tarjeta') ...[
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _numeroOperacionController,
                            focusNode: _numeroOperacionFocusNode,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Número de Operación *',
                              hintText: 'Ingresa el número de operación',
                              prefixIcon: const Icon(Icons.confirmation_number),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                            ),
                            validator: (value) {
                              if (_metodoPago == 'tarjeta' &&
                                  (value == null || value.isEmpty)) {
                                return 'Ingresa el número de operación';
                              }
                              return null;
                            },
                            onFieldSubmitted: (_) {
                              _mostrarResumenVenta();
                            },
                          ),
                        ],
                        const SizedBox(height: 24),

                        // Botón de registrar
                        SizedBox(
                          height: 56,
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
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.check_circle),
                            label: Text(
                              _isLoading ? 'Registrando...' : 'Registrar Venta',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue.shade700,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

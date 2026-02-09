import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/venta.dart';
import '../services/ventas_service.dart';
import '../services/usuarios_service.dart';

class VentaPage extends StatefulWidget {
  const VentaPage({super.key});

  @override
  State<VentaPage> createState() => _VentaPageState();
}

class _VentaPageState extends State<VentaPage> {
  final VentasService _ventasService = VentasService();
  final UsuariosService _usuariosService = UsuariosService();
  final _montoController = TextEditingController();
  final _itemController = TextEditingController();
  final _cantidadController = TextEditingController();
  final _tipoProductoController = TextEditingController();
  final _destinatarioController = TextEditingController();
  final _remitenteController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  String _metodoPago = 'efectivo';
  String _destino = 'coyhaique';
  bool _isLoading = false;
  double _totalHoy = 0.0;
  int _ventasHoy = 0;

  @override
  void initState() {
    super.initState();
    _cargarTotales();
  }

  @override
  void dispose() {
    _montoController.dispose();
    _itemController.dispose();
    _cantidadController.dispose();
    _tipoProductoController.dispose();
    _destinatarioController.dispose();
    _remitenteController.dispose();
    super.dispose();
  }

  Future<void> _cargarTotales() async {
    // Obtener información del usuario actual
    final usuarioActual = await _usuariosService.obtenerUsuarioActual();
    final esAdmin = await _usuariosService.esUsuarioAdmin();
    
    // Si es admin, mostrar todas las ventas, si no, solo las suyas
    final total = esAdmin 
        ? await _ventasService.calcularTotalVentasHoy()
        : await _ventasService.calcularTotalVentasHoyPorUsuario(usuarioActual?.id ?? '');
    
    final ventas = esAdmin
        ? await _ventasService.obtenerVentasHoy()
        : await _ventasService.obtenerVentasHoyPorUsuario(usuarioActual?.id ?? '');

    setState(() {
      _totalHoy = total;
      _ventasHoy = ventas.length;
    });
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
      );

      final resultado = await _ventasService.guardarVenta(venta);

      if (resultado && mounted) {
        // Limpiar campos
        _montoController.clear();
        _itemController.clear();
        _cantidadController.clear();
        _tipoProductoController.clear();
        _destinatarioController.clear();
        _remitenteController.clear();
        setState(() {
          _metodoPago = 'efectivo';
          _destino = 'coyhaique';
        });

        // Actualizar totales
        await _cargarTotales();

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
                        const Text(
                          'Registrar Nueva Venta',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Divider(height: 24),

                        // Destino
                        const Text(
                          'Destino *',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  setState(() {
                                    _destino = 'aysen';
                                  });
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
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  setState(() {
                                    _destino = 'coyhaique';
                                  });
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
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Campos Item y Cantidad lado a lado
                        Row(
                          children: [
                            // Campo Item
                            Expanded(
                              child: TextFormField(
                                controller: _itemController,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'Item *',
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
                                    return 'Ingresa el item';
                                  }
                                  return null;
                                },
                                textInputAction: TextInputAction.next,
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Campo Cantidad
                            Expanded(
                              child: TextFormField(
                                controller: _cantidadController,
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
                                textInputAction: TextInputAction.next,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Campo Tipo de Producto
                        TextFormField(
                          controller: _tipoProductoController,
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
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 16),

                        // Campo de monto (Valor)
                        TextFormField(
                          controller: _montoController,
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
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 16),

                        // Campo Destinatario
                        TextFormField(
                          controller: _destinatarioController,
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
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 16),

                        // Campo Remitente
                        TextFormField(
                          controller: _remitenteController,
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
                          textInputAction: TextInputAction.next,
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
                        Row(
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
                                    width: 2,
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
                                    width: 2,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Botón de registrar
                        SizedBox(
                          height: 56,
                          child: ElevatedButton.icon(
                            onPressed: _isLoading ? null : _registrarVenta,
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

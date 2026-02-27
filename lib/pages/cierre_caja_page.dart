import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/venta.dart';
import '../services/ventas_service.dart';
import '../services/usuarios_service.dart';
import '../services/pdf_service.dart';

class CierreCajaPage extends StatefulWidget {
  const CierreCajaPage({super.key});

  @override
  State<CierreCajaPage> createState() => _CierreCajaPageState();
}

class _CierreCajaPageState extends State<CierreCajaPage> {
  final VentasService _ventasService = VentasService();
  final UsuariosService _usuariosService = UsuariosService();
  final PdfService _pdfService = PdfService();

  bool _isLoading = true;
  List<Venta> _ventasHoy = [];
  List<Venta> _ventasAnuladas = [];
  double _totalEfectivo = 0.0;
  double _totalTarjeta = 0.0;
  double _totalGeneral = 0.0;
  double _totalAnulaciones = 0.0;
  int _cantidadVentasEfectivo = 0;
  int _cantidadVentasTarjeta = 0;
  int _cantidadAnulaciones = 0;

  @override
  void initState() {
    super.initState();
    _cargarDatosCierre();
  }

  Future<void> _cargarDatosCierre() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Verificar si es admin
      final esAdmin = await _usuariosService.esUsuarioAdmin();
      final usuarioActual = await _usuariosService.obtenerUsuarioActual();

      // Obtener ventas según el rol
      List<Venta> ventas;
      List<Venta> ventasAnuladas;
      if (esAdmin) {
        ventas = await _ventasService.obtenerVentasHoy();
        ventasAnuladas = await _ventasService.obtenerVentasAnuladasHoy();
      } else {
        ventas = await _ventasService.obtenerVentasHoyPorUsuario(
          usuarioActual?.id ?? '',
        );
        ventasAnuladas = await _ventasService
            .obtenerVentasAnuladasHoyPorUsuario(usuarioActual?.id ?? '');
      }

      // Filtrar solo ventas activas (no anuladas y tipo 'venta') para los cálculos
      // Por Pagar y Por Facturar no generan ingreso de caja
      final ventasActivas = ventas
          .where((v) => !v.anulada && v.tipoVenta == 'venta')
          .toList();

      // Calcular totales por método para estas ventas activas
      double totalEfectivo = 0.0;
      double totalTarjeta = 0.0;
      double totalAnulaciones = 0.0;

      // Filtrar ventas de hoy por método
      final ventasEfectivo = ventasActivas
          .where((v) => v.metodoPago == 'efectivo')
          .toList();
      final ventasTarjeta = ventasActivas
          .where((v) => v.metodoPago == 'tarjeta')
          .toList();

      // Calcular totales
      for (var venta in ventasEfectivo) {
        totalEfectivo += venta.monto;
      }
      for (var venta in ventasTarjeta) {
        totalTarjeta += venta.monto;
      }
      for (var venta in ventasAnuladas) {
        totalAnulaciones += venta.monto;
      }

      setState(() {
        _ventasHoy = ventasActivas;
        _ventasAnuladas = ventasAnuladas;
        _totalEfectivo = totalEfectivo;
        _totalTarjeta = totalTarjeta;
        _totalGeneral = _totalEfectivo + _totalTarjeta;
        _totalAnulaciones = totalAnulaciones;
        _cantidadVentasEfectivo = ventasEfectivo.length;
        _cantidadVentasTarjeta = ventasTarjeta.length;
        _cantidadAnulaciones = ventasAnuladas.length;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar datos: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _confirmarCierreCaja() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Cierre de Caja'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('¿Estás seguro de realizar el cierre de caja?'),
            const SizedBox(height: 16),
            const Text(
              'Esto generará un reporte y marcará el fin del día.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (confirmar == true && mounted) {
      // Obtener el usuario actual antes de generar el PDF
      final usuarioActual = await _usuariosService.obtenerUsuarioActual();
      final usuarioNombre = usuarioActual?.nombre ?? 'Administrador';

      // Generar PDF del cierre de caja antes de limpiar
      try {
        await _pdfService.generarPdfCierreCaja(
          fecha: DateTime.now(),
          totalEfectivo: _totalEfectivo,
          totalTarjeta: _totalTarjeta,
          totalGeneral: _totalGeneral,
          cantidadVentasEfectivo: _cantidadVentasEfectivo,
          cantidadVentasTarjeta: _cantidadVentasTarjeta,
          usuarioNombre: usuarioNombre,
        );
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Advertencia: Error al generar PDF - $e'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }

      // LIMPIEZA DE VENTAS DESHABILITADA POR SEGURIDAD EN PRODUCCIÓN
      // Las ventas ya NO se eliminan en el cierre de caja para mantener el historial completo
      // El PDF ya fue generado con los datos del día

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Cierre de caja realizado exitosamente. PDF generado.',
            ),
            backgroundColor: Colors.green,
          ),
        );
        // Recargar los datos
        await _cargarDatosCierre();
      }

      /* CÓDIGO ORIGINAL COMENTADO - Las ventas ya NO se eliminan para mantener historial
      final resultado = await _ventasService.limpiarVentasHoy();

      if (resultado && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Cierre de caja realizado exitosamente. Ventas del día limpiadas.',
            ),
            backgroundColor: Colors.green,
          ),
        );
        await _cargarDatosCierre();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al realizar el cierre de caja'),
            backgroundColor: Colors.red,
          ),
        );
      }
      */
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatoMoneda = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
    );
    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm');

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Título y fecha
              Card(
                elevation: 2,
                color: Colors.blue.shade700,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      const Text(
                        'Cierre de Caja',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        formatoFecha.format(DateTime.now()),
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Resumen por método de pago
              Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Resumen por Método de Pago',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Divider(height: 24),

                      // Efectivo
                      _buildMetodoPagoRow(
                        'Efectivo',
                        Icons.money,
                        Colors.green,
                        _cantidadVentasEfectivo,
                        _totalEfectivo,
                        formatoMoneda,
                      ),
                      const SizedBox(height: 12),

                      // Tarjeta
                      _buildMetodoPagoRow(
                        'Tarjeta',
                        Icons.credit_card,
                        Colors.blue,
                        _cantidadVentasTarjeta,
                        _totalTarjeta,
                        formatoMoneda,
                      ),
                      const Divider(height: 24),

                      // Anulaciones (si hay)
                      if (_cantidadAnulaciones > 0) ...[
                        _buildMetodoPagoRow(
                          'Anulaciones',
                          Icons.cancel,
                          Colors.red,
                          _cantidadAnulaciones,
                          _totalAnulaciones,
                          formatoMoneda,
                        ),
                        const Divider(height: 24),
                      ],

                      // Total general
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'TOTAL GENERAL',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            formatoMoneda.format(_totalGeneral),
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total de ventas: ${_ventasHoy.length}',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Lista de ventas
              Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Detalle de Ventas',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Divider(height: 24),

                      if (_ventasHoy.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32.0),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.inbox_outlined,
                                  size: 64,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 16),
                                Text(
                                  'No hay ventas registradas hoy',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _ventasHoy.length,
                          separatorBuilder: (context, index) => const Divider(),
                          itemBuilder: (context, index) {
                            final venta = _ventasHoy[index];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: venta.metodoPago == 'efectivo'
                                    ? Colors.green.shade100
                                    : Colors.blue.shade100,
                                child: Icon(
                                  venta.metodoPago == 'efectivo'
                                      ? Icons.money
                                      : Icons.credit_card,
                                  color: venta.metodoPago == 'efectivo'
                                      ? Colors.green.shade700
                                      : Colors.blue.shade700,
                                ),
                              ),
                              title: Text(
                                formatoMoneda.format(venta.monto),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    venta.descripcion == null ||
                                            venta.descripcion!.isEmpty
                                        ? 'Sin descripción'
                                        : venta.descripcion!,
                                  ),
                                  Text(
                                    formatoFecha.format(venta.fecha),
                                    style: const TextStyle(fontSize: 12),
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
              const SizedBox(height: 16),

              // Lista de anulaciones (si hay)
              if (_ventasAnuladas.isNotEmpty)
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.cancel, color: Colors.red.shade700),
                            const SizedBox(width: 8),
                            const Text(
                              'Ventas Anuladas',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _ventasAnuladas.length,
                          separatorBuilder: (context, index) => const Divider(),
                          itemBuilder: (context, index) {
                            final venta = _ventasAnuladas[index];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.red.shade100,
                                child: Icon(
                                  Icons.cancel,
                                  color: Colors.red.shade700,
                                ),
                              ),
                              title: Text(
                                'Boleta N° ${venta.numeroBoleta} - ${formatoMoneda.format(venta.monto)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Motivo: ${venta.motivoAnulacion ?? 'Sin motivo'}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.red,
                                    ),
                                  ),
                                  if (venta.fechaAnulacion != null)
                                    Text(
                                      'Anulada: ${formatoFecha.format(venta.fechaAnulacion!)}',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  if (venta.usuarioAnulacion != null)
                                    Text(
                                      'Por: ${venta.usuarioAnulacion}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                ],
                              ),
                              isThreeLine: true,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              if (_ventasAnuladas.isNotEmpty) const SizedBox(height: 16),

              // Botón de confirmar cierre
              SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _ventasHoy.isEmpty ? null : _confirmarCierreCaja,
                  icon: const Icon(Icons.check_circle),
                  label: const Text(
                    'Confirmar Cierre de Caja',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
      floatingActionButton: FloatingActionButton(
        onPressed: _cargarDatosCierre,
        tooltip: 'Actualizar',
        child: const Icon(Icons.refresh),
      ),
    );
  }

  Widget _buildMetodoPagoRow(
    String metodo,
    IconData icono,
    Color color,
    int cantidad,
    double total,
    NumberFormat formatoMoneda,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icono, color: color, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  metodo,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '$cantidad ${cantidad == 1 ? 'venta' : 'ventas'}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          Text(
            formatoMoneda.format(total),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

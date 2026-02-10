import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/venta.dart';
import '../services/ventas_service.dart';
import '../services/usuarios_service.dart';

class AnularVentaPage extends StatefulWidget {
  const AnularVentaPage({super.key});

  @override
  State<AnularVentaPage> createState() => _AnularVentaPageState();
}

class _AnularVentaPageState extends State<AnularVentaPage> {
  final VentasService _ventasService = VentasService();
  final UsuariosService _usuariosService = UsuariosService();

  bool _isLoading = true;
  bool _esAdmin = false;
  List<Venta> _ventas = [];
  List<Venta> _ventasFiltradas = [];
  String _filtroDestino = 'todos';
  String _filtroMetodo = 'todos';
  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  final TextEditingController _busquedaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargarVentas();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  Future<void> _cargarVentas() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final esAdmin = await _usuariosService.esUsuarioAdmin();
      final usuarioActual = await _usuariosService.obtenerUsuarioActual();

      List<Venta> ventas;
      if (esAdmin) {
        ventas = await _ventasService.obtenerVentas();
      } else {
        ventas = await _ventasService.obtenerVentasPorUsuario(
          usuarioActual?.id ?? '',
        );
      }

      // Filtrar solo ventas no anuladas
      ventas = ventas.where((v) => !v.anulada).toList();

      // Ordenar por fecha descendente (más reciente primero)
      ventas.sort((a, b) => b.fecha.compareTo(a.fecha));

      setState(() {
        _esAdmin = esAdmin;
        _ventas = ventas;
        _ventasFiltradas = ventas;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar ventas: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _aplicarFiltros() {
    setState(() {
      _ventasFiltradas = _ventas.where((venta) {
        // Filtro por destino
        if (_filtroDestino != 'todos' && venta.destino != _filtroDestino) {
          return false;
        }

        // Filtro por método de pago
        if (_filtroMetodo != 'todos' && venta.metodoPago != _filtroMetodo) {
          return false;
        }

        // Filtro por rango de fechas
        if (_fechaInicio != null) {
          final fechaInicioNormalizada = DateTime(
            _fechaInicio!.year,
            _fechaInicio!.month,
            _fechaInicio!.day,
          );
          final fechaVentaNormalizada = DateTime(
            venta.fecha.year,
            venta.fecha.month,
            venta.fecha.day,
          );
          if (fechaVentaNormalizada.isBefore(fechaInicioNormalizada)) {
            return false;
          }
        }

        if (_fechaFin != null) {
          final fechaFinNormalizada = DateTime(
            _fechaFin!.year,
            _fechaFin!.month,
            _fechaFin!.day,
          );
          final fechaVentaNormalizada = DateTime(
            venta.fecha.year,
            venta.fecha.month,
            venta.fecha.day,
          );
          if (fechaVentaNormalizada.isAfter(fechaFinNormalizada)) {
            return false;
          }
        }

        // Filtro por búsqueda de texto
        if (_busquedaController.text.isNotEmpty) {
          final busqueda = _busquedaController.text.toLowerCase();
          return venta.numeroBoleta.toLowerCase().contains(busqueda) ||
              venta.destinatario.toLowerCase().contains(busqueda) ||
              venta.remitente.toLowerCase().contains(busqueda) ||
              venta.usuarioNombre.toLowerCase().contains(busqueda);
        }

        return true;
      }).toList();
    });
  }

  void _limpiarFiltros() {
    setState(() {
      _filtroDestino = 'todos';
      _filtroMetodo = 'todos';
      _fechaInicio = null;
      _fechaFin = null;
      _busquedaController.clear();
      _ventasFiltradas = _ventas;
    });
  }

  Future<void> _seleccionarFecha(BuildContext context, bool esInicio) async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('es', 'CL'),
    );

    if (fecha != null) {
      setState(() {
        if (esInicio) {
          _fechaInicio = fecha;
        } else {
          _fechaFin = fecha;
        }
      });
      _aplicarFiltros();
    }
  }

  Future<void> _anularVenta(Venta venta) async {
    // Solicitar motivo de anulación
    final TextEditingController motivoController = TextEditingController();
    final motivo = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Anular Venta'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¿Confirmas que deseas anular la boleta N° ${venta.numeroBoleta}?',
            ),
            const SizedBox(height: 16),
            const Text(
              'Motivo de anulación:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: motivoController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Ingresa el motivo de la anulación',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Esta acción no se puede deshacer.',
              style: TextStyle(
                color: Colors.red,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              motivoController.dispose();
              Navigator.of(context).pop(null);
            },
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (motivoController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Debes ingresar un motivo'),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }
              Navigator.of(context).pop(motivoController.text.trim());
              motivoController.dispose();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Anular'),
          ),
        ],
      ),
    );

    if (motivo == null || motivo.isEmpty) return;

    try {
      // Obtener usuario actual
      final usuarioActual = await _usuariosService.obtenerUsuarioActual();

      // Anular la venta
      final resultado = await _ventasService.anularVenta(
        venta.id,
        motivo,
        usuarioActual?.nombre ?? 'Desconocido',
      );

      if (resultado && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Venta N° ${venta.numeroBoleta} anulada exitosamente',
            ),
            backgroundColor: Colors.green,
          ),
        );

        // Recargar las ventas
        await _cargarVentas();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al anular la venta'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al anular: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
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

    return Scaffold(
      body: Column(
        children: [
          // Panel de filtros
          Card(
            margin: const EdgeInsets.all(8.0),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Filtros de Búsqueda',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  // Campo de búsqueda
                  TextField(
                    controller: _busquedaController,
                    decoration: InputDecoration(
                      labelText: 'Buscar por boleta, destinatario o remitente',
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                      suffixIcon: _busquedaController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _busquedaController.clear();
                                _aplicarFiltros();
                              },
                            )
                          : null,
                    ),
                    onChanged: (value) => _aplicarFiltros(),
                  ),
                  const SizedBox(height: 12),

                  // Filtros en fila
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _filtroDestino,
                          decoration: const InputDecoration(
                            labelText: 'Destino',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'todos',
                              child: Text('Todos'),
                            ),
                            DropdownMenuItem(
                              value: 'coyhaique',
                              child: Text('Coyhaique'),
                            ),
                            DropdownMenuItem(
                              value: 'aysen',
                              child: Text('Aysén'),
                            ),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _filtroDestino = value!;
                            });
                            _aplicarFiltros();
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _filtroMetodo,
                          decoration: const InputDecoration(
                            labelText: 'Método de Pago',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'todos',
                              child: Text('Todos'),
                            ),
                            DropdownMenuItem(
                              value: 'efectivo',
                              child: Text('Efectivo'),
                            ),
                            DropdownMenuItem(
                              value: 'tarjeta',
                              child: Text('Tarjeta'),
                            ),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _filtroMetodo = value!;
                            });
                            _aplicarFiltros();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Filtros de fecha
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_today),
                          label: Text(
                            _fechaInicio != null
                                ? 'Desde: ${DateFormat('dd/MM/yyyy').format(_fechaInicio!)}'
                                : 'Fecha Inicio',
                          ),
                          onPressed: () => _seleccionarFecha(context, true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_today),
                          label: Text(
                            _fechaFin != null
                                ? 'Hasta: ${DateFormat('dd/MM/yyyy').format(_fechaFin!)}'
                                : 'Fecha Fin',
                          ),
                          onPressed: () => _seleccionarFecha(context, false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Botón limpiar filtros
                  ElevatedButton.icon(
                    icon: const Icon(Icons.clear_all),
                    label: const Text('Limpiar Filtros'),
                    onPressed: _limpiarFiltros,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey.shade300,
                      foregroundColor: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Contador de resultados
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: Text(
              '${_ventasFiltradas.length} venta(s) encontrada(s)',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),

          // Lista de ventas
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _ventasFiltradas.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.receipt_long,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No se encontraron ventas',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(8.0),
                    itemCount: _ventasFiltradas.length,
                    itemBuilder: (context, index) {
                      final venta = _ventasFiltradas[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8.0),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: venta.metodoPago == 'efectivo'
                                ? Colors.green.shade100
                                : Colors.blue.shade100,
                            child: Text(
                              venta.icono,
                              style: const TextStyle(fontSize: 20),
                            ),
                          ),
                          title: Text(
                            'Boleta N° ${venta.numeroBoleta}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Monto: ${formatoMoneda.format(venta.monto)}',
                              ),
                              Text('Destino: ${venta.destinoLegible}'),
                              Text(
                                'Fecha: ${formatoFecha.format(venta.fecha)}',
                              ),
                              if (_esAdmin)
                                Text(
                                  'Usuario: ${venta.usuarioNombre}',
                                  style: const TextStyle(
                                    fontStyle: FontStyle.italic,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.cancel, color: Colors.red),
                            onPressed: () => _anularVenta(venta),
                            tooltip: 'Anular',
                          ),
                          isThreeLine: true,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

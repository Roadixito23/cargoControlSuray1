import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/venta.dart';
import '../services/ventas_service.dart';
import '../services/usuarios_service.dart';

class AuditoriaPage extends StatefulWidget {
  const AuditoriaPage({super.key});

  @override
  State<AuditoriaPage> createState() => _AuditoriaPageState();
}

class _AuditoriaPageState extends State<AuditoriaPage> {
  final VentasService _ventasService = VentasService();
  final UsuariosService _usuariosService = UsuariosService();
  
  List<Venta> _ventas = [];
  List<Venta> _ventasFiltradas = [];
  bool _isLoading = true;
  String _filtroSeleccionado = 'hoy'; // hoy, mes, año, todas
  DateTime _fechaSeleccionada = DateTime.now();
  String? _usuarioSeleccionado; // null = todos los usuarios
  List<String> _usuariosDisponibles = [];

  @override
  void initState() {
    super.initState();
    _cargarVentas();
  }

  Future<void> _cargarVentas() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final ventas = await _ventasService.obtenerVentas();
      
      // Obtener lista única de usuarios
      final usuarios = await _usuariosService.obtenerUsuarios();
      final usuariosConVentas = ventas.map((v) => v.usuarioId).toSet();
      final usuariosNombres = usuarios
          .where((u) => usuariosConVentas.contains(u.id))
          .map((u) => u.nombre)
          .toList();
      
      setState(() {
        _ventas = ventas;
        _usuariosDisponibles = ['Todos', ...usuariosNombres];
        _aplicarFiltro();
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

  void _aplicarFiltro() {
    List<Venta> resultado = [];

    switch (_filtroSeleccionado) {
      case 'hoy':
        resultado = _ventas.where((venta) {
          return venta.fecha.year == _fechaSeleccionada.year &&
              venta.fecha.month == _fechaSeleccionada.month &&
              venta.fecha.day == _fechaSeleccionada.day;
        }).toList();
        break;
      case 'mes':
        resultado = _ventas.where((venta) {
          return venta.fecha.year == _fechaSeleccionada.year &&
              venta.fecha.month == _fechaSeleccionada.month;
        }).toList();
        break;
      case 'año':
        resultado = _ventas.where((venta) {
          return venta.fecha.year == _fechaSeleccionada.year;
        }).toList();
        break;
      case 'todas':
        resultado = _ventas;
        break;
    }

    // Filtrar por usuario si se seleccionó uno específico
    if (_usuarioSeleccionado != null && _usuarioSeleccionado != 'Todos') {
      resultado = resultado.where((venta) => 
        venta.usuarioNombre == _usuarioSeleccionado
      ).toList();
    }

    setState(() {
      _ventasFiltradas = resultado.reversed.toList();
    });
  }

  Future<void> _seleccionarFecha() async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaSeleccionada,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('es', 'ES'),
    );

    if (fecha != null) {
      setState(() {
        _fechaSeleccionada = fecha;
        _aplicarFiltro();
      });
    }
  }

  double _calcularTotal() {
    return _ventasFiltradas.fold(0.0, (sum, venta) => sum + venta.monto);
  }

  Map<String, double> _calcularTotalPorMetodo() {
    double efectivo = 0.0;
    double tarjeta = 0.0;

    for (var venta in _ventasFiltradas) {
      if (venta.metodoPago == 'efectivo') {
        efectivo += venta.monto;
      } else {
        tarjeta += venta.monto;
      }
    }

    return {'efectivo': efectivo, 'tarjeta': tarjeta};
  }

  Map<String, int> _calcularVentasPorDestino() {
    Map<String, int> resultado = {'aysen': 0, 'coyhaique': 0};

    for (var venta in _ventasFiltradas) {
      resultado[venta.destino] = (resultado[venta.destino] ?? 0) + 1;
    }

    return resultado;
  }

  @override
  Widget build(BuildContext context) {
    final formatoMoneda = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
    );
    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm');

    final total = _calcularTotal();
    final totalesPorMetodo = _calcularTotalPorMetodo();
    final ventasPorDestino = _calcularVentasPorDestino();

    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Filtros
                  Card(
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Filtros de Auditoría',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                label: const Text('Hoy'),
                                selected: _filtroSeleccionado == 'hoy',
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() {
                                      _filtroSeleccionado = 'hoy';
                                      _fechaSeleccionada = DateTime.now();
                                      _aplicarFiltro();
                                    });
                                  }
                                },
                              ),
                              ChoiceChip(
                                label: const Text('Este Mes'),
                                selected: _filtroSeleccionado == 'mes',
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() {
                                      _filtroSeleccionado = 'mes';
                                      _fechaSeleccionada = DateTime.now();
                                      _aplicarFiltro();
                                    });
                                  }
                                },
                              ),
                              ChoiceChip(
                                label: const Text('Este Año'),
                                selected: _filtroSeleccionado == 'año',
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() {
                                      _filtroSeleccionado = 'año';
                                      _fechaSeleccionada = DateTime.now();
                                      _aplicarFiltro();
                                    });
                                  }
                                },
                              ),
                              ChoiceChip(
                                label: const Text('Todas'),
                                selected: _filtroSeleccionado == 'todas',
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() {
                                      _filtroSeleccionado = 'todas';
                                      _aplicarFiltro();
                                    });
                                  }
                                },
                              ),
                            ],
                          ),
                          
                          // Filtro por usuario
                          if (_usuariosDisponibles.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              value: _usuarioSeleccionado ?? 'Todos',
                              decoration: const InputDecoration(
                                labelText: 'Usuario',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.person),
                              ),
                              items: _usuariosDisponibles.map((usuario) {
                                return DropdownMenuItem(
                                  value: usuario,
                                  child: Text(usuario),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _usuarioSeleccionado = value;
                                  _aplicarFiltro();
                                });
                              },
                            ),
                          ],
                          
                          if (_filtroSeleccionado != 'todas') ...[
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              onPressed: _seleccionarFecha,
                              icon: const Icon(Icons.calendar_today),
                              label: Text(
                                'Fecha: ${DateFormat('dd/MM/yyyy').format(_fechaSeleccionada)}',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Resumen
                  Row(
                    children: [
                      Expanded(
                        child: Card(
                          elevation: 4,
                          color: Colors.blue.shade50,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              children: [
                                Icon(Icons.attach_money,
                                    size: 32, color: Colors.blue.shade700),
                                const SizedBox(height: 8),
                                const Text('Total'),
                                const SizedBox(height: 4),
                                Text(
                                  formatoMoneda.format(total),
                                  style: TextStyle(
                                    fontSize: 20,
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
                              children: [
                                Icon(Icons.receipt,
                                    size: 32, color: Colors.green.shade700),
                                const SizedBox(height: 8),
                                const Text('Ventas'),
                                const SizedBox(height: 4),
                                Text(
                                  _ventasFiltradas.length.toString(),
                                  style: TextStyle(
                                    fontSize: 20,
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
                  const SizedBox(height: 16),

                  // Desglose por método de pago
                  Card(
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Por Método de Pago',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Divider(),
                          Row(
                            children: [
                              Icon(Icons.money, color: Colors.green.shade700),
                              const SizedBox(width: 8),
                              const Text('Efectivo:'),
                              const Spacer(),
                              Text(
                                formatoMoneda
                                    .format(totalesPorMetodo['efectivo']),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(Icons.credit_card,
                                  color: Colors.blue.shade700),
                              const SizedBox(width: 8),
                              const Text('Datáfono:'),
                              const Spacer(),
                              Text(
                                formatoMoneda
                                    .format(totalesPorMetodo['datafono']),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Desglose por destino
                  Card(
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Por Destino',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Divider(),
                          Row(
                            children: [
                              Icon(Icons.location_on,
                                  color: Colors.purple.shade700),
                              const SizedBox(width: 8),
                              const Text('Aysén:'),
                              const Spacer(),
                              Text(
                                '${ventasPorDestino['aysen']} envíos',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(Icons.location_on,
                                  color: Colors.purple.shade700),
                              const SizedBox(width: 8),
                              const Text('Coyhaique:'),
                              const Spacer(),
                              Text(
                                '${ventasPorDestino['coyhaique']} envíos',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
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
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Detalle de Ventas',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.refresh),
                                onPressed: _cargarVentas,
                                tooltip: 'Actualizar',
                              ),
                            ],
                          ),
                          const Divider(),
                          if (_ventasFiltradas.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(32.0),
                              child: Center(
                                child: Text(
                                  'No hay ventas para el filtro seleccionado',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ),
                            )
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _ventasFiltradas.length,
                              separatorBuilder: (context, index) =>
                                  const Divider(),
                              itemBuilder: (context, index) {
                                final venta = _ventasFiltradas[index];
                                return ListTile(
                                  dense: true,
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.purple.shade100,
                                    child: Text(
                                      '#',
                                      style: TextStyle(
                                        color: Colors.purple.shade700,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    'Boleta #${venta.numeroBoleta}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          'Destinatario: ${venta.destinatario}'),
                                      Text(
                                          'Destino: ${venta.destinoLegible}'),
                                      Text(formatoFecha.format(venta.fecha)),
                                    ],
                                  ),
                                  trailing: Text(
                                    formatoMoneda.format(venta.monto),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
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

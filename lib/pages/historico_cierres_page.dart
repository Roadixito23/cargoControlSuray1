import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../models/venta.dart';
import '../services/ventas_service.dart';
import '../services/usuarios_service.dart';

class HistoricoCierresPage extends StatefulWidget {
  const HistoricoCierresPage({super.key});

  @override
  State<HistoricoCierresPage> createState() => _HistoricoCierresPageState();
}

class _HistoricoCierresPageState extends State<HistoricoCierresPage> {
  final VentasService _ventasService = VentasService();
  final UsuariosService _usuariosService = UsuariosService();

  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  bool _isLoading = true;
  bool _esAdmin = false;

  Map<DateTime, List<Venta>> _ventasPorDia = {};

  // Datos del día seleccionado
  List<Venta> _ventasDiaSeleccionado = [];
  double _totalEfectivoDia = 0.0;
  double _totalTarjetaDia = 0.0;
  double _totalGeneralDia = 0.0;
  int _cantidadVentasDia = 0;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Verificar si es admin
      final esAdmin = await _usuariosService.esUsuarioAdmin();
      final usuarioActual = await _usuariosService.obtenerUsuarioActual();

      // Obtener todas las ventas
      List<Venta> ventas;
      if (esAdmin) {
        ventas = await _ventasService.obtenerVentas();
      } else {
        ventas = await _ventasService.obtenerVentasPorUsuario(
          usuarioActual?.id ?? '',
        );
      }

      // Filtrar ventas de los últimos 3 meses y no anuladas
      final tresMesesAtras = DateTime.now().subtract(const Duration(days: 90));
      ventas = ventas.where((venta) {
        return !venta.anulada && venta.fecha.isAfter(tresMesesAtras);
      }).toList();

      // Organizar ventas por día
      final ventasPorDia = <DateTime, List<Venta>>{};
      for (var venta in ventas) {
        final fechaNormalizada = DateTime(
          venta.fecha.year,
          venta.fecha.month,
          venta.fecha.day,
        );

        if (!ventasPorDia.containsKey(fechaNormalizada)) {
          ventasPorDia[fechaNormalizada] = [];
        }
        ventasPorDia[fechaNormalizada]!.add(venta);
      }

      setState(() {
        _esAdmin = esAdmin;
        _ventasPorDia = ventasPorDia;
        _isLoading = false;
      });

      // Calcular datos del día seleccionado
      _calcularDatosDia(_selectedDay ?? _focusedDay);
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

  void _calcularDatosDia(DateTime dia) {
    final diaNormalizado = DateTime(dia.year, dia.month, dia.day);
    final ventasDia = _ventasPorDia[diaNormalizado] ?? [];

    double totalEfectivo = 0.0;
    double totalTarjeta = 0.0;

    for (var venta in ventasDia) {
      if (venta.metodoPago == 'efectivo') {
        totalEfectivo += venta.monto;
      } else {
        totalTarjeta += venta.monto;
      }
    }

    setState(() {
      _ventasDiaSeleccionado = ventasDia;
      _totalEfectivoDia = totalEfectivo;
      _totalTarjetaDia = totalTarjeta;
      _totalGeneralDia = totalEfectivo + totalTarjeta;
      _cantidadVentasDia = ventasDia.length;
    });
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    if (!isSameDay(_selectedDay, selectedDay)) {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = focusedDay;
      });
      _calcularDatosDia(selectedDay);
    }
  }

  List<Venta> _getVentasParaDia(DateTime dia) {
    final diaNormalizado = DateTime(dia.year, dia.month, dia.day);
    return _ventasPorDia[diaNormalizado] ?? [];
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
        child: Column(
          children: [
            // Encabezado
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.blue.shade700, Colors.blue.shade500],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Histórico de Cierres',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Últimos 3 meses',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ),

            // Calendario
            Card(
              margin: const EdgeInsets.all(16.0),
              elevation: 4,
              child: TableCalendar(
                firstDay: DateTime.now().subtract(const Duration(days: 90)),
                lastDay: DateTime.now(),
                focusedDay: _focusedDay,
                calendarFormat: _calendarFormat,
                locale: 'es_CL',
                startingDayOfWeek: StartingDayOfWeek.monday,
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                onDaySelected: _onDaySelected,
                onFormatChanged: (format) {
                  if (_calendarFormat != format) {
                    setState(() {
                      _calendarFormat = format;
                    });
                  }
                },
                onPageChanged: (focusedDay) {
                  _focusedDay = focusedDay;
                },
                eventLoader: _getVentasParaDia,
                calendarStyle: CalendarStyle(
                  todayDecoration: BoxDecoration(
                    color: Colors.blue.shade300,
                    shape: BoxShape.circle,
                  ),
                  selectedDecoration: BoxDecoration(
                    color: Colors.blue.shade700,
                    shape: BoxShape.circle,
                  ),
                  markerDecoration: BoxDecoration(
                    color: Colors.green.shade700,
                    shape: BoxShape.circle,
                  ),
                  weekendTextStyle: const TextStyle(color: Colors.red),
                ),
                headerStyle: HeaderStyle(
                  formatButtonVisible: true,
                  titleCentered: true,
                  formatButtonShowsNext: false,
                  formatButtonDecoration: BoxDecoration(
                    color: Colors.blue.shade700,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  formatButtonTextStyle: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                  ),
                  titleTextStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                daysOfWeekStyle: DaysOfWeekStyle(
                  weekdayStyle: const TextStyle(fontWeight: FontWeight.bold),
                  weekendStyle: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.red.shade700,
                  ),
                ),
              ),
            ),

            // Resumen del día seleccionado
            if (_selectedDay != null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  'Cierre del ${DateFormat('EEEE, d \'de\' MMMM \'de\' yyyy', 'es_CL').format(_selectedDay!)}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade900,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),

              // Tarjetas de resumen
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  children: [
                    // Total de ventas
                    Card(
                      elevation: 3,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.purple.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.shopping_cart,
                                color: Colors.purple.shade700,
                                size: 32,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Total de Ventas',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  Text(
                                    '$_cantidadVentasDia ventas',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.purple.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Efectivo
                    Card(
                      elevation: 3,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.green.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.money,
                                color: Colors.green.shade700,
                                size: 32,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Efectivo',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  Text(
                                    formatoMoneda.format(_totalEfectivoDia),
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Tarjeta
                    Card(
                      elevation: 3,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.credit_card,
                                color: Colors.blue.shade700,
                                size: 32,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Tarjeta',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  Text(
                                    formatoMoneda.format(_totalTarjetaDia),
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Total General
                    Card(
                      elevation: 3,
                      color: Colors.blue.shade700,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.attach_money,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'TOTAL GENERAL',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.white70,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    formatoMoneda.format(_totalGeneralDia),
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Lista de ventas del día
              if (_ventasDiaSeleccionado.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    children: [
                      Icon(Icons.receipt_long, color: Colors.blue.shade700),
                      const SizedBox(width: 8),
                      const Text(
                        'Detalle de Ventas',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  itemCount: _ventasDiaSeleccionado.length,
                  itemBuilder: (context, index) {
                    final venta = _ventasDiaSeleccionado[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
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
                          'Boleta #${venta.numeroBoleta}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Destinatario: ${venta.destinatario}'),
                            Text(formatoFecha.format(venta.fecha)),
                            if (_esAdmin)
                              Text(
                                'Usuario: ${venta.usuarioNombre}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                          ],
                        ),
                        trailing: Text(
                          formatoMoneda.format(venta.monto),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
              ] else ...[
                Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    children: [
                      Icon(
                        Icons.inbox_outlined,
                        size: 64,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No hay ventas registradas en esta fecha',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _cargarDatos,
        tooltip: 'Actualizar',
        child: const Icon(Icons.refresh),
      ),
    );
  }
}

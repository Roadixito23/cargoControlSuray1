import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../models/venta.dart';
import '../services/ventas_service.dart';
import '../services/usuarios_service.dart';

// ─── Colores constantes ────────────────────────────────────────────────────
const _kNavy = Color(0xFF3D4A8A);
const _kBg = Color(0xFFF4F6FB);

class HistoricoCierresPage extends StatefulWidget {
  const HistoricoCierresPage({super.key});

  @override
  State<HistoricoCierresPage> createState() => _HistoricoCierresPageState();
}

class _HistoricoCierresPageState extends State<HistoricoCierresPage>
    with SingleTickerProviderStateMixin {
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

  // Llave para AnimatedSwitcher del panel derecho
  Object _rightPanelKey = Object();

  late final AnimationController _entryCtrl;
  late final Animation<Offset> _slideAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;

    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0.06, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));
    _fadeAnim = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);

    _cargarDatos();
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    setState(() => _isLoading = true);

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

      final tresMesesAtras = DateTime.now().subtract(const Duration(days: 90));
      ventas = ventas.where((v) {
        return !v.anulada && v.fecha.isAfter(tresMesesAtras);
      }).toList();

      final ventasPorDia = <DateTime, List<Venta>>{};
      for (var venta in ventas) {
        final key = DateTime(venta.fecha.year, venta.fecha.month, venta.fecha.day);
        (ventasPorDia[key] ??= []).add(venta);
      }

      setState(() {
        _esAdmin = esAdmin;
        _ventasPorDia = ventasPorDia;
        _isLoading = false;
      });

      _calcularDatosDia(_selectedDay ?? _focusedDay);
      _entryCtrl.forward(from: 0);
    } catch (e) {
      setState(() => _isLoading = false);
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
    final key = DateTime(dia.year, dia.month, dia.day);
    final ventas = _ventasPorDia[key] ?? [];

    double efectivo = 0, tarjeta = 0;
    for (var v in ventas) {
      if (v.metodoPago == 'efectivo') {
        efectivo += v.monto;
      } else {
        tarjeta += v.monto;
      }
    }

    setState(() {
      _ventasDiaSeleccionado = ventas;
      _totalEfectivoDia = efectivo;
      _totalTarjetaDia = tarjeta;
      _totalGeneralDia = efectivo + tarjeta;
      _cantidadVentasDia = ventas.length;
      _rightPanelKey = Object(); // trigger AnimatedSwitcher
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
    final key = DateTime(dia.year, dia.month, dia.day);
    return _ventasPorDia[key] ?? [];
  }

  // ─── Build ──────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: _kBg,
        body: Center(child: CircularProgressIndicator(color: _kNavy)),
      );
    }

    return Scaffold(
      backgroundColor: _kBg,
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Panel izquierdo: Calendario ────────────────────────────
            Expanded(
              flex: 4,
              child: _CalendarPanel(
                focusedDay: _focusedDay,
                selectedDay: _selectedDay,
                calendarFormat: _calendarFormat,
                onDaySelected: _onDaySelected,
                onFormatChanged: (f) {
                  if (_calendarFormat != f) setState(() => _calendarFormat = f);
                },
                onPageChanged: (d) => setState(() => _focusedDay = d),
                eventLoader: _getVentasParaDia,
              ),
            ),

            const SizedBox(width: 16),

            // ── Panel derecho: Resumen + Detalle ───────────────────────
            Expanded(
              flex: 5,
              child: SlideTransition(
                position: _slideAnim,
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.03),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: _selectedDay == null
                        ? _EmptyRightPanel(key: const ValueKey('empty'))
                        : _DayPanel(
                            key: ValueKey(_rightPanelKey),
                            selectedDay: _selectedDay!,
                            ventas: _ventasDiaSeleccionado,
                            totalEfectivo: _totalEfectivoDia,
                            totalTarjeta: _totalTarjetaDia,
                            totalGeneral: _totalGeneralDia,
                            cantidadVentas: _cantidadVentasDia,
                            esAdmin: _esAdmin,
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _cargarDatos,
        tooltip: 'Actualizar',
        backgroundColor: _kNavy,
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// Panel izquierdo — Calendario
// ══════════════════════════════════════════════════════════════════════════════
class _CalendarPanel extends StatelessWidget {
  const _CalendarPanel({
    required this.focusedDay,
    required this.selectedDay,
    required this.calendarFormat,
    required this.onDaySelected,
    required this.onFormatChanged,
    required this.onPageChanged,
    required this.eventLoader,
  });

  final DateTime focusedDay;
  final DateTime? selectedDay;
  final CalendarFormat calendarFormat;
  final void Function(DateTime, DateTime) onDaySelected;
  final void Function(CalendarFormat) onFormatChanged;
  final void Function(DateTime) onPageChanged;
  final List<Venta> Function(DateTime) eventLoader;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            color: _kNavy,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Histórico de Cierres',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Últimos 3 meses',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),

          // Calendario
          Padding(
            padding: const EdgeInsets.all(8),
            child: TableCalendar(
              firstDay: DateTime.now().subtract(const Duration(days: 90)),
              lastDay: DateTime.now(),
              focusedDay: focusedDay,
              calendarFormat: calendarFormat,
              locale: 'es_CL',
              startingDayOfWeek: StartingDayOfWeek.monday,
              selectedDayPredicate: (day) => isSameDay(selectedDay, day),
              onDaySelected: onDaySelected,
              onFormatChanged: onFormatChanged,
              onPageChanged: onPageChanged,
              eventLoader: eventLoader,
              calendarStyle: CalendarStyle(
                todayDecoration: BoxDecoration(
                  color: _kNavy.withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                ),
                selectedDecoration: const BoxDecoration(
                  color: _kNavy,
                  shape: BoxShape.circle,
                ),
                markerDecoration: BoxDecoration(
                  color: Colors.green.shade600,
                  shape: BoxShape.circle,
                ),
                markerSize: 5.5,
                weekendTextStyle: const TextStyle(color: Colors.red),
                outsideDaysVisible: false,
              ),
              headerStyle: HeaderStyle(
                formatButtonVisible: true,
                titleCentered: true,
                formatButtonShowsNext: false,
                formatButtonDecoration: BoxDecoration(
                  color: _kNavy,
                  borderRadius: BorderRadius.circular(20),
                ),
                formatButtonTextStyle: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                ),
                titleTextStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _kNavy,
                ),
                leftChevronIcon:
                    const Icon(Icons.chevron_left, color: _kNavy),
                rightChevronIcon:
                    const Icon(Icons.chevron_right, color: _kNavy),
              ),
              daysOfWeekStyle: DaysOfWeekStyle(
                weekdayStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _kNavy,
                  fontSize: 12,
                ),
                weekendStyle: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.red.shade600,
                  fontSize: 12,
                ),
              ),
            ),
          ),

          // Leyenda
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.green.shade600,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Días con ventas',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(width: 16),
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: _kNavy,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Día seleccionado',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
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

// ══════════════════════════════════════════════════════════════════════════════
// Panel derecho vacío
// ══════════════════════════════════════════════════════════════════════════════
class _EmptyRightPanel extends StatelessWidget {
  const _EmptyRightPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 400,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_today_outlined,
                size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              'Selecciona un día en el calendario',
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// Panel derecho con datos del día
// ══════════════════════════════════════════════════════════════════════════════
class _DayPanel extends StatelessWidget {
  const _DayPanel({
    super.key,
    required this.selectedDay,
    required this.ventas,
    required this.totalEfectivo,
    required this.totalTarjeta,
    required this.totalGeneral,
    required this.cantidadVentas,
    required this.esAdmin,
  });

  final DateTime selectedDay;
  final List<Venta> ventas;
  final double totalEfectivo;
  final double totalTarjeta;
  final double totalGeneral;
  final int cantidadVentas;
  final bool esAdmin;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
    );
    final fmtFecha = DateFormat('dd/MM/yyyy HH:mm');
    final tituloFecha = DateFormat(
      "EEEE, d 'de' MMMM 'de' yyyy",
      'es_CL',
    ).format(selectedDay);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Header del día ──────────────────────────────────────────
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            color: cantidadVentas > 0
                ? const Color(0xFF2E7D6E)
                : _kNavy,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tituloFecha,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  cantidadVentas > 0
                      ? '$cantidadVentas ${cantidadVentas == 1 ? 'venta registrada' : 'ventas registradas'}'
                      : 'Sin ventas en este día',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),

          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Tarjetas de resumen ────────────────────────────
                  _SummaryGrid(
                    cantidadVentas: cantidadVentas,
                    totalEfectivo: totalEfectivo,
                    totalTarjeta: totalTarjeta,
                    totalGeneral: totalGeneral,
                    fmt: fmt,
                  ),

                  const SizedBox(height: 20),

                  // ── Detalle de ventas ──────────────────────────────
                  if (ventas.isNotEmpty) ...[
                    Row(
                      children: [
                        const Icon(
                          Icons.receipt_long,
                          color: _kNavy,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Detalle de ventas',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _kNavy,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: _kNavy.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${ventas.length}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _kNavy,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...ventas.map(
                      (venta) => _VentaTile(
                        venta: venta,
                        esAdmin: esAdmin,
                        fmt: fmt,
                        fmtFecha: fmtFecha,
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 24),
                    Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 56,
                            color: Colors.grey.shade300,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No hay ventas en esta fecha',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// Grid de tarjetas de resumen (2×2)
// ══════════════════════════════════════════════════════════════════════════════
class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({
    required this.cantidadVentas,
    required this.totalEfectivo,
    required this.totalTarjeta,
    required this.totalGeneral,
    required this.fmt,
  });

  final int cantidadVentas;
  final double totalEfectivo;
  final double totalTarjeta;
  final double totalGeneral;
  final NumberFormat fmt;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                label: 'Total ventas',
                value: '$cantidadVentas',
                icon: Icons.shopping_bag_outlined,
                iconColor: Colors.purple.shade600,
                bgColor: Colors.purple.shade50,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SummaryCard(
                label: 'Efectivo',
                value: fmt.format(totalEfectivo),
                icon: Icons.money,
                iconColor: Colors.green.shade700,
                bgColor: Colors.green.shade50,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                label: 'Tarjeta',
                value: fmt.format(totalTarjeta),
                icon: Icons.credit_card,
                iconColor: Colors.blue.shade700,
                bgColor: Colors.blue.shade50,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SummaryCard(
                label: 'TOTAL GENERAL',
                value: fmt.format(totalGeneral),
                icon: Icons.attach_money,
                iconColor: Colors.white,
                bgColor: _kNavy,
                isHighlighted: true,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    this.isHighlighted = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final labelColor = isHighlighted
        ? Colors.white.withValues(alpha: 0.8)
        : Colors.grey.shade600;
    final valueColor = isHighlighted ? Colors.white : Colors.grey.shade900;
    final iconBg = isHighlighted
        ? Colors.white.withValues(alpha: 0.18)
        : bgColor;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isHighlighted ? _kNavy : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: isHighlighted
            ? null
            : Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: (isHighlighted ? _kNavy : Colors.black)
                .withValues(alpha: isHighlighted ? 0.18 : 0.05),
            blurRadius: isHighlighted ? 12 : 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: labelColor,
                    fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
                    letterSpacing: isHighlighted ? 0.5 : 0,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: valueColor,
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

// ══════════════════════════════════════════════════════════════════════════════
// Tile individual de venta
// ══════════════════════════════════════════════════════════════════════════════
class _VentaTile extends StatelessWidget {
  const _VentaTile({
    required this.venta,
    required this.esAdmin,
    required this.fmt,
    required this.fmtFecha,
  });

  final Venta venta;
  final bool esAdmin;
  final NumberFormat fmt;
  final DateFormat fmtFecha;

  @override
  Widget build(BuildContext context) {
    final esEfectivo = venta.metodoPago == 'efectivo';
    final iconColor =
        esEfectivo ? Colors.green.shade700 : Colors.blue.shade700;
    final iconBg =
        esEfectivo ? Colors.green.shade50 : Colors.blue.shade50;
    final icon = esEfectivo ? Icons.money : Icons.credit_card;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Ícono método de pago
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Boleta #${venta.numeroBoleta}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Destinatario: ${venta.destinatario}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                  ),
                ),
                Text(
                  fmtFecha.format(venta.fecha),
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                  ),
                ),
                if (esAdmin)
                  Text(
                    'Vendedor: ${venta.usuarioNombre}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade500,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
          ),

          // Monto
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                fmt.format(venta.monto),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _kNavy,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  esEfectivo ? 'Efectivo' : 'Tarjeta',
                  style: TextStyle(
                    fontSize: 11,
                    color: iconColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

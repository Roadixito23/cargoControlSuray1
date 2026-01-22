import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'models/venta.dart';
import 'services/ventas_service.dart';

void main() {
  runApp(const CargoControlApp());
}

class CargoControlApp extends StatelessWidget {
  const CargoControlApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cargo Control Suray',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final VentasService _ventasService = VentasService();
  List<Venta> _ventas = [];
  double _totalHoy = 0.0;
  double _totalGeneral = 0.0;
  Map<String, double> _totalPorMetodo = {};
  bool _isLoading = true;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final ventas = await _ventasService.obtenerVentas();
      final totalHoy = await _ventasService.calcularTotalVentasHoy();
      final totalGeneral = await _ventasService.calcularTotalVentas();
      final totalPorMetodo = await _ventasService.calcularTotalPorMetodo();

      setState(() {
        _ventas = ventas.reversed.toList();
        _totalHoy = totalHoy;
        _totalGeneral = totalGeneral;
        _totalPorMetodo = totalPorMetodo;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _mostrarMensaje('Error al cargar datos: \$e');
    }
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  Future<void> _mostrarDialogoNuevaVenta() async {
    final montoController = TextEditingController();
    final descripcionController = TextEditingController();
    String metodoPago = 'efectivo';

    final resultado = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Nueva Venta'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: montoController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Monto',
                    prefixText: '\$',
                    border: OutlineInputBorder(),
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descripcionController,
                  decoration: const InputDecoration(
                    labelText: 'Descripción (opcional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Método de pago:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                RadioListTile<String>(
                  title: const Row(
                    children: [
                      Text('💵 Efectivo'),
                    ],
                  ),
                  value: 'efectivo',
                  groupValue: metodoPago,
                  onChanged: (value) {
                    setDialogState(() {
                      metodoPago = value!;
                    });
                  },
                ),
                RadioListTile<String>(
                  title: const Row(
                    children: [
                      Text('💳 Datáfono'),
                    ],
                  ),
                  value: 'datafono',
                  groupValue: metodoPago,
                  onChanged: (value) {
                    setDialogState(() {
                      metodoPago = value!;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                final montoText = montoController.text.trim();
                if (montoText.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ingresa un monto')),
                  );
                  return;
                }

                final monto = double.tryParse(montoText);
                if (monto == null || monto <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Monto inválido')),
                  );
                  return;
                }

                final venta = Venta(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  monto: monto,
                  metodoPago: metodoPago,
                  fecha: DateTime.now(),
                  descripcion: descripcionController.text.trim().isEmpty
                      ? null
                      : descripcionController.text.trim(),
                );

                final guardado = await _ventasService.guardarVenta(venta);
                Navigator.pop(context, guardado);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (resultado == true) {
      _mostrarMensaje('Venta registrada exitosamente');
      await _cargarDatos();
    }
  }

  Widget _buildPantallaInicio() {
    final formatCurrency = NumberFormat.currency(symbol: '\$', decimalDigits: 2);

    return RefreshIndicator(
      onRefresh: _cargarDatos,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(Icons.calendar_today, size: 48, color: Colors.blue),
                  const SizedBox(height: 12),
                  const Text(
                    'Total Hoy',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    formatCurrency.format(_totalHoy),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text('💵', style: TextStyle(fontSize: 32)),
                        const SizedBox(height: 8),
                        const Text('Efectivo', style: TextStyle(fontSize: 14)),
                        const SizedBox(height: 4),
                        Text(
                          formatCurrency.format(_totalPorMetodo['efectivo'] ?? 0),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text('💳', style: TextStyle(fontSize: 32)),
                        const SizedBox(height: 8),
                        const Text('Datáfono', style: TextStyle(fontSize: 14)),
                        const SizedBox(height: 4),
                        Text(
                          formatCurrency.format(_totalPorMetodo['datafono'] ?? 0),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Últimas Ventas',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedIndex = 1;
                  });
                },
                child: const Text('Ver todas'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_ventas.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.inbox_outlined, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'No hay ventas registradas',
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            ...(_ventas.take(5).map((venta) => _buildVentaCard(venta))),
        ],
      ),
    );
  }

  Widget _buildVentaCard(Venta venta) {
    final formatCurrency = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    final formatDate = DateFormat('dd/MM/yyyy HH:mm');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          child: Text(venta.icono, style: const TextStyle(fontSize: 20)),
        ),
        title: Text(
          formatCurrency.format(venta.monto),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(venta.metodoPagoLegible),
            if (venta.descripcion != null && venta.descripcion!.isNotEmpty)
              Text(
                venta.descripcion!,
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
            Text(
              formatDate.format(venta.fecha),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.red),
          onPressed: () => _confirmarEliminarVenta(venta),
        ),
      ),
    );
  }

  Widget _buildPantallaHistorial() {
    return RefreshIndicator(
      onRefresh: _cargarDatos,
      child: _ventas.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox_outlined, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No hay ventas registradas',
                    style: TextStyle(color: Colors.grey, fontSize: 18),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _ventas.length,
              itemBuilder: (context, index) => _buildVentaCard(_ventas[index]),
            ),
    );
  }

  Widget _buildPantallaEstadisticas() {
    final formatCurrency = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    final ventasHoy = _ventas.where((v) {
      final hoy = DateTime.now();
      return v.fecha.year == hoy.year &&
          v.fecha.month == hoy.month &&
          v.fecha.day == hoy.day;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Icon(Icons.analytics_outlined, size: 48, color: Colors.blue),
                const SizedBox(height: 12),
                const Text(
                  'Total General',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                Text(
                  formatCurrency.format(_totalGeneral),
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Resumen',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const Divider(),
                _buildEstadisticaRow(
                  'Total de ventas',
                  _ventas.length.toString(),
                  Icons.shopping_cart_outlined,
                ),
                _buildEstadisticaRow(
                  'Ventas hoy',
                  ventasHoy.length.toString(),
                  Icons.today_outlined,
                ),
                _buildEstadisticaRow(
                  'Efectivo',
                  formatCurrency.format(_totalPorMetodo['efectivo'] ?? 0),
                  Icons.money,
                ),
                _buildEstadisticaRow(
                  'Datáfono',
                  formatCurrency.format(_totalPorMetodo['datafono'] ?? 0),
                  Icons.credit_card,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'API Key Configurada',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const Divider(),
                Text(
                  _ventasService.apiKey,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Esta clave se puede usar para integración con backend',
                  style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEstadisticaRow(String titulo, String valor, IconData icono) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icono, color: Colors.blue),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              titulo,
              style: const TextStyle(fontSize: 16),
            ),
          ),
          Text(
            valor,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmarEliminarVenta(Venta venta) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Venta'),
        content: Text(
          '¿Estás seguro de eliminar esta venta de \$\${venta.monto.toStringAsFixed(2)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      final eliminado = await _ventasService.eliminarVenta(venta.id);
      if (eliminado) {
        _mostrarMensaje('Venta eliminada');
        await _cargarDatos();
      } else {
        _mostrarMensaje('Error al eliminar venta');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Cargo Control Suray'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _cargarDatos,
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(
              index: _selectedIndex,
              children: [
                _buildPantallaInicio(),
                _buildPantallaHistorial(),
                _buildPantallaEstadisticas(),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Historial',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Estadísticas',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _mostrarDialogoNuevaVenta,
        icon: const Icon(Icons.add),
        label: const Text('Nueva Venta'),
      ),
    );
  }
}

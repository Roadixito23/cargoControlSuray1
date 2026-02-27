import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/venta.dart';
import '../services/ventas_service.dart';
import '../services/usuarios_service.dart';

class BuscarEnvioPage extends StatefulWidget {
  const BuscarEnvioPage({super.key});

  @override
  State<BuscarEnvioPage> createState() => _BuscarEnvioPageState();
}

class _BuscarEnvioPageState extends State<BuscarEnvioPage> {
  final VentasService _ventasService = VentasService();
  final UsuariosService _usuariosService = UsuariosService();
  final _busquedaController = TextEditingController();
  final _globalBusquedaController = TextEditingController();
  final _busquedaAysenController = TextEditingController();
  final _busquedaCoyhaiqueController = TextEditingController();

  List<Venta> _todasVentas = [];
  List<Venta> _ventasFiltradas = [];
  List<Venta> _ventasAysen = [];
  List<Venta> _ventasCoyhaique = [];
  List<Venta> _aysenFiltradas = [];
  List<Venta> _coyhaiqueFiltradas = [];
  List<Venta> _ventasHoy = [];
  bool _isLoading = true;
  bool _mostrarResultados = false;
  bool _esAdmin = false;
  String _globalQuery = '';

  @override
  void initState() {
    super.initState();
    _cargarVentas();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    _globalBusquedaController.dispose();
    _busquedaAysenController.dispose();
    _busquedaCoyhaiqueController.dispose();
    super.dispose();
  }

  Future<void> _cargarVentas() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Verificar si es admin
      final esAdmin = await _usuariosService.esUsuarioAdmin();
      final usuarioActual = await _usuariosService.obtenerUsuarioActual();

      // Obtener ventas según el rol
      List<Venta> ventas;
      List<Venta> ventasHoy;
      if (esAdmin) {
        ventas = await _ventasService.obtenerVentas();
        ventasHoy = await _ventasService.obtenerVentasHoy();
      } else {
        ventas = await _ventasService.obtenerVentasPorUsuario(
          usuarioActual?.id ?? '',
        );
        ventasHoy = await _ventasService.obtenerVentasHoyPorUsuario(
          usuarioActual?.id ?? '',
        );
      }

      // Filtrar solo ventas no anuladas para mostrar
      ventasHoy = ventasHoy.where((v) => !v.anulada).toList();

      // Ordenar por fecha descendente (más reciente primero)
      ventasHoy.sort((a, b) => b.fecha.compareTo(a.fecha));

      setState(() {
        _todasVentas = ventas;
        _ventasAysen = ventas.where((v) => v.destino == 'aysen').toList();
        _ventasCoyhaique = ventas.where((v) => v.destino == 'coyhaique').toList();
        // Inicializar filtrados igual que las listas base
        _aysenFiltradas = List.from(_ventasAysen);
        _coyhaiqueFiltradas = List.from(_ventasCoyhaique);
        _ventasHoy = ventasHoy;
        _esAdmin = esAdmin;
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

  void _buscarVentas(String query) {
    if (query.isEmpty) {
      setState(() {
        _ventasFiltradas = [];
        _mostrarResultados = false;
      });
      return;
    }

    final queryLower = query.toLowerCase();

    final resultados = _todasVentas.where((venta) {
      // Buscar por número de boleta (prioridad alta)
      if (venta.numeroBoleta.toLowerCase().contains(queryLower)) {
        return true;
      }

      // Buscar por destinatario (prioridad alta)
      if (venta.destinatario.toLowerCase().contains(queryLower)) {
        return true;
      }

      // Buscar por remitente
      if (venta.remitente.toLowerCase().contains(queryLower)) {
        return true;
      }

      // Buscar por tipo de producto
      if (venta.tipoProducto.toLowerCase().contains(queryLower)) {
        return true;
      }

      // Buscar por ID
      if (venta.id.toLowerCase().contains(queryLower)) {
        return true;
      }

      // Buscar por descripción
      if (venta.descripcion != null &&
          venta.descripcion!.toLowerCase().contains(queryLower)) {
        return true;
      }

      // Buscar por monto
      if (venta.monto.toString().contains(queryLower)) {
        return true;
      }

      // Buscar por método de pago
      if (venta.metodoPago.toLowerCase().contains(queryLower)) {
        return true;
      }

      return false;
    }).toList();

    setState(() {
      _ventasFiltradas = resultados;
      _mostrarResultados = true;
    });
  }

  void _buscarGlobal(String query) {
    _globalQuery = query.toLowerCase();
    _applyFilters();
  }

  void _buscarAysen(String query) {
    final q = query.toLowerCase();
    _aysenFiltradas = _filterListByQuery(_ventasAysen, _globalQuery)
        .where((v) {
      return v.numeroBoleta.toLowerCase().contains(q) ||
          v.destinatario.toLowerCase().contains(q) ||
          v.remitente.toLowerCase().contains(q);
    }).toList();
    setState(() {});
  }

  void _buscarCoyhaique(String query) {
    final q = query.toLowerCase();
    _coyhaiqueFiltradas = _filterListByQuery(_ventasCoyhaique, _globalQuery)
        .where((v) {
      return v.numeroBoleta.toLowerCase().contains(q) ||
          v.destinatario.toLowerCase().contains(q) ||
          v.remitente.toLowerCase().contains(q);
    }).toList();
    setState(() {});
  }

  List<Venta> _filterListByQuery(List<Venta> source, String globalQuery) {
    if (globalQuery.isEmpty) return List.from(source);
    return source.where((venta) {
      final fechaStr = DateFormat('dd/MM/yyyy').format(venta.fecha);
      return venta.numeroBoleta.toLowerCase().contains(globalQuery) ||
          venta.destinatario.toLowerCase().contains(globalQuery) ||
          fechaStr.toLowerCase().contains(globalQuery);
    }).toList();
  }

  void _applyFilters() {
    _aysenFiltradas = _filterListByQuery(_ventasAysen, _globalQuery);
    _coyhaiqueFiltradas = _filterListByQuery(_ventasCoyhaique, _globalQuery);

    // Aplicar filtros por tabla si hay textos en sus cajas
    final qa = _busquedaAysenController.text.trim().toLowerCase();
    final qc = _busquedaCoyhaiqueController.text.trim().toLowerCase();

    if (qa.isNotEmpty) {
      _aysenFiltradas = _aysenFiltradas.where((v) {
        return v.numeroBoleta.toLowerCase().contains(qa) ||
            v.destinatario.toLowerCase().contains(qa) ||
            v.remitente.toLowerCase().contains(qa);
      }).toList();
    }

    if (qc.isNotEmpty) {
      _coyhaiqueFiltradas = _coyhaiqueFiltradas.where((v) {
        return v.numeroBoleta.toLowerCase().contains(qc) ||
            v.destinatario.toLowerCase().contains(qc) ||
            v.remitente.toLowerCase().contains(qc);
      }).toList();
    }

    setState(() {});
  }

  Future<void> _mostrarDetalleVenta(Venta venta) async {
    final formatoMoneda = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
    );
    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm:ss');
    final formatoPrecio = NumberFormat('#,##0', 'es_CL');

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Detalle Envío N° ${venta.numeroBoleta}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetalleRow('N° Transacción:', venta.numeroBoleta),
              const Divider(),
              _buildDetalleRow('Destino:', venta.destinoLegible),
              const Divider(),
              _buildDetalleRow(
                  'Item:', '${venta.item} / ${venta.cantidad}'),
              const Divider(),

              // Artículos: si hay lista detallada la muestra; si no, muestra el tipo simple
              if (venta.tiposArticulos != null &&
                  venta.tiposArticulos!.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    'Artículos (${venta.tiposArticulos!.length}):',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                ...venta.tiposArticulos!.asMap().entries.map((entry) {
                  final i = entry.key;
                  final art = entry.value;
                  final precio =
                      (art['precio'] as num?)?.toDouble() ?? 0.0;
                  return _buildDetalleRow(
                    'Art. ${i + 1}:',
                    '${art['tipo'] ?? ''}  —  \$${formatoPrecio.format(precio)}',
                  );
                }),
                const Divider(),
              ] else ...[
                _buildDetalleRow('Tipo de Producto:', venta.tipoProducto),
                const Divider(),
              ],

              _buildDetalleRow('Valor Total:', formatoMoneda.format(venta.monto)),
              const Divider(),
              _buildDetalleRow('Destinatario:', venta.destinatario),
              const Divider(),
              _buildDetalleRow('Remitente:', venta.remitente),
              const Divider(),
              _buildDetalleRow(
                'Método de Pago:',
                venta.metodoPago == 'efectivo' ? 'Efectivo' : 'Tarjeta',
              ),
              const Divider(),
              _buildDetalleRow('Fecha:', formatoFecha.format(venta.fecha)),
              const Divider(),
              _buildDetalleRow(
                'Descripción:',
                venta.descripcion == null || venta.descripcion!.isEmpty
                    ? 'Sin descripción'
                    : venta.descripcion!,
              ),
              const Divider(),
              _buildDetalleRow(
                  'N° Operación:', venta.numeroOperacion ?? 'Sin operación'),
              const Divider(),
              _buildDetalleRow('ID Sistema:', venta.id),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
          // ELIMINACIÓN DESHABILITADA POR SEGURIDAD EN PRODUCCIÓN
          // Para proteger los datos, la funcionalidad de eliminar ha sido deshabilitada
          // Si necesitas anular una venta, usa la pantalla "Anular Venta"
        ],
      ),
    );
  }

  Widget _buildDetalleRow(String label, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
          Expanded(child: Text(valor, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }

  // FUNCIÓN DESHABILITADA POR SEGURIDAD EN PRODUCCIÓN
  // La eliminación directa de ventas ha sido deshabilitada para proteger los datos
  // Usa la pantalla "Anular Venta" en su lugar
  /*
  Future<void> _confirmarEliminarVenta(Venta venta) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Eliminación'),
        content: const Text('¿Estás seguro de que deseas eliminar esta venta?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true && mounted) {
      final resultado = await _ventasService.eliminarVenta(venta.id);

      if (resultado && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Venta eliminada exitosamente'),
            backgroundColor: Colors.green,
          ),
        );

        // Recargar ventas
        await _cargarVentas();

        // Volver a buscar
        _buscarVentas(_busquedaController.text);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al eliminar la venta'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  */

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
          // Buscador global (arriba de ambas tablas)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: TextField(
                  controller: _globalBusquedaController,
                  decoration: const InputDecoration(
                    hintText: 'Buscar por nombre, fecha (dd/MM/yyyy) o Nº envío',
                    prefixIcon: Icon(Icons.search),
                    border: InputBorder.none,
                  ),
                  onChanged: _buscarGlobal,
                ),
              ),
            ),
          ),

          // Tablas por destino
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        // construir secciones como widgets reutilizables
                        final aysenSection = Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Card(
                            elevation: 2,
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.place,
                                        color: Colors.deepPurple.shade700,
                                      ),
                                      const SizedBox(width: 12),
                                      const Expanded(
                                        child: Text(
                                          'Envíos desde Aysén',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.deepPurple.shade700,
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          '${_aysenFiltradas.length}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _busquedaAysenController,
                                    decoration: const InputDecoration(
                                      hintText:
                                          'Buscar en Aysén por Nº transacción, nombre o remitente',
                                      prefixIcon: Icon(Icons.search),
                                      border: OutlineInputBorder(),
                                    ),
                                    onChanged: _buscarAysen,
                                  ),
                                  const SizedBox(height: 8),
                                  if (_aysenFiltradas.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.all(24.0),
                                      child: Center(
                                        child: Column(
                                          children: [
                                            Icon(
                                              Icons.inbox_outlined,
                                              size: 48,
                                              color: Colors.grey.shade400,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              'No hay envíos desde Aysén',
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  else
                                    _buildTablaVentas(
                                      _aysenFiltradas,
                                      formatoMoneda,
                                      formatoFecha,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );

                        final coyhaiqueSection = Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Card(
                            elevation: 2,
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.place,
                                        color: Colors.teal.shade700,
                                      ),
                                      const SizedBox(width: 12),
                                      const Expanded(
                                        child: Text(
                                          'Envíos desde Coyhaique',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.teal.shade700,
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          '${_coyhaiqueFiltradas.length}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _busquedaCoyhaiqueController,
                                    decoration: const InputDecoration(
                                      hintText:
                                          'Buscar en Coyhaique por Nº transacción, nombre o remitente',
                                      prefixIcon: Icon(Icons.search),
                                      border: OutlineInputBorder(),
                                    ),
                                    onChanged: _buscarCoyhaique,
                                  ),
                                  const SizedBox(height: 8),
                                  if (_coyhaiqueFiltradas.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.all(24.0),
                                      child: Center(
                                        child: Column(
                                          children: [
                                            Icon(
                                              Icons.inbox_outlined,
                                              size: 48,
                                              color: Colors.grey.shade400,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              'No hay envíos desde Coyhaique',
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  else
                                    _buildTablaVentas(
                                      _coyhaiqueFiltradas,
                                      formatoMoneda,
                                      formatoFecha,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );

                        if (constraints.maxWidth >= 800) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: aysenSection),
                              const SizedBox(width: 12),
                              Expanded(child: coyhaiqueSection),
                            ],
                          );
                        }

                        return Column(
                          children: [
                            aysenSection,
                            const SizedBox(height: 12),
                            coyhaiqueSection,
                            const SizedBox(height: 16),
                          ],
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _cargarVentas,
        tooltip: 'Actualizar',
        child: const Icon(Icons.refresh),
      ),
    );
  }

  Widget _buildVentaCard(
    Venta venta,
    NumberFormat formatoMoneda,
    DateFormat formatoFecha,
  ) {
    return Card(
      elevation: 2,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: venta.metodoPago == 'efectivo'
              ? Colors.green.shade100
              : Colors.blue.shade100,
          child: Icon(
            venta.metodoPago == 'efectivo' ? Icons.money : Icons.credit_card,
            color: venta.metodoPago == 'efectivo'
                ? Colors.green.shade700
                : Colors.blue.shade700,
          ),
        ),
        title: Text(
          'N° ${venta.numeroBoleta} - ${formatoMoneda.format(venta.monto)}',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.person, size: 14, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Destinatario: ${venta.destinatario}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(Icons.location_on, size: 14, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  'Destino: ${venta.destinoLegible}',
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              formatoFecha.format(venta.fecha),
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            if (_esAdmin && venta.usuarioNombre.isNotEmpty)
              Text(
                'Usuario: ${venta.usuarioNombre}',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade500,
                  fontStyle: FontStyle.italic,
                ),
              ),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () => _mostrarDetalleVenta(venta),
      ),
    );
  }

  Widget _buildTablaVentas(
    List<Venta> ventas,
    NumberFormat formatoMoneda,
    DateFormat formatoFecha,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('N° Transacción')),
          DataColumn(label: Text('Destinatario')),
          DataColumn(label: Text('Destino')),
          DataColumn(label: Text('Fecha')),
          DataColumn(label: Text('Monto')),
        ],
        rows: ventas.map((v) {
          return DataRow(
            cells: [
              DataCell(Text(v.numeroBoleta), onTap: () => _mostrarDetalleVenta(v)),
              DataCell(Text(v.destinatario), onTap: () => _mostrarDetalleVenta(v)),
              DataCell(Text(v.destinoLegible), onTap: () => _mostrarDetalleVenta(v)),
              DataCell(Text(formatoFecha.format(v.fecha)), onTap: () => _mostrarDetalleVenta(v)),
              DataCell(Text(formatoMoneda.format(v.monto)), onTap: () => _mostrarDetalleVenta(v)),
            ],
          );
        }).toList(),
      ),
    );
  }
}

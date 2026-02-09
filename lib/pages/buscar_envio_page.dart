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

  List<Venta> _todasVentas = [];
  List<Venta> _ventasFiltradas = [];
  bool _isLoading = true;
  bool _mostrarResultados = false;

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
      // Verificar si es admin
      final esAdmin = await _usuariosService.esUsuarioAdmin();
      final usuarioActual = await _usuariosService.obtenerUsuarioActual();
      
      // Obtener ventas según el rol
      List<Venta> ventas;
      if (esAdmin) {
        ventas = await _ventasService.obtenerVentas();
      } else {
        ventas = await _ventasService.obtenerVentasPorUsuario(usuarioActual?.id ?? '');
      }

      setState(() {
        _todasVentas = ventas;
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

  Future<void> _mostrarDetalleVenta(Venta venta) async {
    final formatoMoneda = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
    );
    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm:ss');

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Detalle Envío #${venta.numeroBoleta}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetalleRow('Número de Boleta:', venta.numeroBoleta),
              const Divider(),
              _buildDetalleRow('Destino:', venta.destinoLegible),
              const Divider(),
              _buildDetalleRow('Item:', venta.item),
              const Divider(),
              _buildDetalleRow('Tipo de Producto:', venta.tipoProducto),
              const Divider(),
              _buildDetalleRow('Valor:', formatoMoneda.format(venta.monto)),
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
              _buildDetalleRow('ID Sistema:', venta.id),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              _confirmarEliminarVenta(venta);
            },
            icon: const Icon(Icons.delete),
            label: const Text('Eliminar'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
          ),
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
          // Barra de búsqueda
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: TextField(
                  controller: _busquedaController,
                  decoration: const InputDecoration(
                    hintText:
                        'Buscar por Nº boleta, destinatario, remitente...',
                    prefixIcon: Icon(Icons.search),
                    border: InputBorder.none,
                  ),
                  onChanged: _buscarVentas,
                ),
              ),
            ),
          ),

          // Resultados
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _mostrarResultados
                ? _ventasFiltradas.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.search_off,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No se encontraron resultados',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          itemCount: _ventasFiltradas.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final venta = _ventasFiltradas[index];
                            return Card(
                              elevation: 2,
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.purple.shade100,
                                  child: Text(
                                    '#',
                                    style: TextStyle(
                                      color: Colors.purple.shade700,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  'Boleta #${venta.numeroBoleta} - ${formatoMoneda.format(venta.monto)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.person,
                                          size: 14,
                                          color: Colors.grey.shade600,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            'Destinatario: ${venta.destinatario}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.location_on,
                                          size: 14,
                                          color: Colors.grey.shade600,
                                        ),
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
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                                trailing: const Icon(Icons.arrow_forward_ios),
                                onTap: () => _mostrarDetalleVenta(venta),
                              ),
                            );
                          },
                        )
                : Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search,
                          size: 80,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Busca una venta o envío',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Ingresa número de boleta o nombre de destinatario',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

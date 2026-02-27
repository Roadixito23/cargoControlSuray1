class Venta {
  final String id;
  final String numeroBoleta; // Número secuencial formato AYS-000001 o COY-000001
  final double monto;
  final String metodoPago; // 'efectivo' o 'tarjeta'
  final DateTime fecha;
  final String? descripcion;
  final String destino; // 'aysen' o 'coyhaique'
  final String item; // Número formato 00
  final String cantidad; // Cantidad formato 00 (descriptivo)
  final String tipoProducto;
  final List<Map<String, dynamic>>? tiposArticulos; // Lista de {tipo, precio} cuando cantidad > 1
  final String destinatario;
  final String remitente;
  final String usuarioId; // ID del usuario que realizó la venta
  final String usuarioNombre; // Nombre del usuario para mostrar
  final String? numeroOperacion; // Número de operación para tarjetas
  final bool anulada; // Indica si la venta está anulada
  final String? motivoAnulacion; // Motivo de la anulación
  final DateTime? fechaAnulacion; // Fecha de anulación
  final String? usuarioAnulacion; // Usuario que anuló la venta
  final String tipoVenta; // 'venta', 'por_pagar', 'por_facturar'

  Venta({
    required this.id,
    required this.numeroBoleta,
    required this.monto,
    required this.metodoPago,
    required this.fecha,
    this.descripcion,
    required this.destino,
    required this.item,
    required this.cantidad,
    required this.tipoProducto,
    this.tiposArticulos,
    required this.destinatario,
    required this.remitente,
    required this.usuarioId,
    required this.usuarioNombre,
    this.numeroOperacion,
    this.anulada = false,
    this.motivoAnulacion,
    this.fechaAnulacion,
    this.usuarioAnulacion,
    this.tipoVenta = 'venta',
  });

  // Convertir a JSON para almacenamiento
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'numeroBoleta': numeroBoleta,
      'monto': monto,
      'metodoPago': metodoPago,
      'fecha': fecha.toIso8601String(),
      'descripcion': descripcion,
      'destino': destino,
      'item': item,
      'cantidad': cantidad,
      'tipoProducto': tipoProducto,
      'tiposArticulos': tiposArticulos,
      'destinatario': destinatario,
      'remitente': remitente,
      'usuarioId': usuarioId,
      'usuarioNombre': usuarioNombre,
      'numeroOperacion': numeroOperacion,
      'anulada': anulada,
      'motivoAnulacion': motivoAnulacion,
      'fechaAnulacion': fechaAnulacion?.toIso8601String(),
      'usuarioAnulacion': usuarioAnulacion,
      'tipoVenta': tipoVenta,
    };
  }

  // Crear desde JSON
  factory Venta.fromJson(Map<String, dynamic> json) {
    return Venta(
      id: json['id'] as String,
      numeroBoleta: json['numeroBoleta'] as String? ?? '000000',
      monto: (json['monto'] as num).toDouble(),
      metodoPago: json['metodoPago'] as String,
      fecha: DateTime.parse(json['fecha'] as String),
      descripcion: json['descripcion'] as String?,
      destino: json['destino'] as String? ?? 'coyhaique',
      item: json['item'] as String? ?? '00',
      cantidad: json['cantidad'] as String? ?? '00',
      tipoProducto: json['tipoProducto'] as String? ?? '',
      tiposArticulos: json['tiposArticulos'] != null
          ? List<Map<String, dynamic>>.from(
              (json['tiposArticulos'] as List)
                  .map((e) => Map<String, dynamic>.from(e as Map)),
            )
          : null,
      destinatario: json['destinatario'] as String? ?? '',
      remitente: json['remitente'] as String? ?? '',
      usuarioId: json['usuarioId'] as String? ?? 'admin',
      usuarioNombre: json['usuarioNombre'] as String? ?? 'Administrador',
      numeroOperacion: json['numeroOperacion'] as String?,
      anulada: json['anulada'] as bool? ?? false,
      motivoAnulacion: json['motivoAnulacion'] as String?,
      fechaAnulacion: json['fechaAnulacion'] != null
          ? DateTime.parse(json['fechaAnulacion'] as String)
          : null,
      usuarioAnulacion: json['usuarioAnulacion'] as String?,
      tipoVenta: json['tipoVenta'] as String? ?? 'venta',
    );
  }

  // Método de pago legible
  String get metodoPagoLegible {
    return metodoPago == 'efectivo' ? 'Efectivo' : 'Tarjeta';
  }

  // Destino legible
  String get destinoLegible {
    return destino == 'aysen' ? 'Aysén' : 'Coyhaique';
  }

  // Tipo de venta legible
  String get tipoVentaLegible {
    switch (tipoVenta) {
      case 'por_pagar':
        return 'Por Pagar';
      case 'por_facturar':
        return 'Por Facturar';
      default:
        return 'Venta';
    }
  }

  bool get esTipoVentaNormal => tipoVenta == 'venta';

  // Ícono según método de pago
  String get icono {
    return metodoPago == 'efectivo' ? '💵' : '💳';
  }
}

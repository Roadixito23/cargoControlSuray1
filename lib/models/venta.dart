class Venta {
  final String id;
  final String numeroBoleta; // Número secuencial formato 000001
  final double monto;
  final String metodoPago; // 'efectivo' o 'tarjeta'
  final DateTime fecha;
  final String? descripcion;
  final String destino; // 'aysen' o 'coyhaique'
  final String item; // Número formato 00
  final String cantidad; // Cantidad formato 00 (descriptivo)
  final String tipoProducto;
  final String destinatario;
  final String remitente;
  final String usuarioId; // ID del usuario que realizó la venta
  final String usuarioNombre; // Nombre del usuario para mostrar
  final String? numeroOperacion; // Número de operación para tarjetas
  final bool anulada; // Indica si la venta está anulada
  final String? motivoAnulacion; // Motivo de la anulación
  final DateTime? fechaAnulacion; // Fecha de anulación
  final String? usuarioAnulacion; // Usuario que anuló la venta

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
    required this.destinatario,
    required this.remitente,
    required this.usuarioId,
    required this.usuarioNombre,
    this.numeroOperacion,
    this.anulada = false,
    this.motivoAnulacion,
    this.fechaAnulacion,
    this.usuarioAnulacion,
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
      'destinatario': destinatario,
      'remitente': remitente,
      'usuarioId': usuarioId,
      'usuarioNombre': usuarioNombre,
      'numeroOperacion': numeroOperacion,
      'anulada': anulada,
      'motivoAnulacion': motivoAnulacion,
      'fechaAnulacion': fechaAnulacion?.toIso8601String(),
      'usuarioAnulacion': usuarioAnulacion,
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

  // Ícono según método de pago
  String get icono {
    return metodoPago == 'efectivo' ? '💵' : '💳';
  }
}

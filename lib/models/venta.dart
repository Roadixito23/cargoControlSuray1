class Venta {
  final String id;
  final double monto;
  final String metodoPago; // 'efectivo' o 'datafono'
  final DateTime fecha;
  final String? descripcion;

  Venta({
    required this.id,
    required this.monto,
    required this.metodoPago,
    required this.fecha,
    this.descripcion,
  });

  // Convertir a JSON para almacenamiento
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'monto': monto,
      'metodoPago': metodoPago,
      'fecha': fecha.toIso8601String(),
      'descripcion': descripcion,
    };
  }

  // Crear desde JSON
  factory Venta.fromJson(Map<String, dynamic> json) {
    return Venta(
      id: json['id'] as String,
      monto: (json['monto'] as num).toDouble(),
      metodoPago: json['metodoPago'] as String,
      fecha: DateTime.parse(json['fecha'] as String),
      descripcion: json['descripcion'] as String?,
    );
  }

  // Método de pago legible
  String get metodoPagoLegible {
    return metodoPago == 'efectivo' ? 'Efectivo' : 'Datáfono';
  }

  // Ícono según método de pago
  String get icono {
    return metodoPago == 'efectivo' ? '💵' : '💳';
  }
}

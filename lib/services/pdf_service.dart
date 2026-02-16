import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../models/venta.dart';

class PdfService {
  // Ancho de papel térmico de 80mm en puntos (1mm = 2.83465 puntos)
  static const double anchoPapel = 80 * 2.83465; // ~227 puntos
  static const double alturaPapel = 842; // Altura estándar (ajustable)

  /// Genera un PDF con formato de ticket térmico de 80mm
  Future<void> generarPdfVenta(Venta venta) async {
    final pdf = pw.Document();

    // Formato de fecha
    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm', 'es_CL');
    final fechaFormateada = formatoFecha.format(venta.fecha);

    // Formato de moneda
    final formatoMoneda = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
    );
    final montoFormateado = formatoMoneda.format(venta.monto);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(anchoPapel, alturaPapel),
        margin: pw.EdgeInsets.all(10),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Encabezado: Suray Cargo a la izquierda y N° Transacción a la derecha
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Suray Cargo
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Suray',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'Cargo',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  // N° Transacción con RUT y marco
                  pw.Container(
                    padding: pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      border: pw.Border.all(
                        color: PdfColors.black,
                        width: 2,
                      ),
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text(
                          'RUT: 76.334.380-4',
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'N° Transacción',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          venta.numeroBoleta,
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 15),

              // Línea separadora
              pw.Divider(thickness: 1),

              pw.SizedBox(height: 10),

              // Fecha
              _buildCampo('Fecha:', fechaFormateada),
              pw.SizedBox(height: 8),

              // Item y Cantidad
              _buildCampo('Item:', '${venta.item}/${venta.cantidad}'),
              pw.SizedBox(height: 8),

              // Destinatario
              _buildCampo('Destinatario:', venta.destinatario),
              pw.SizedBox(height: 8),

              // Remitente
              _buildCampo('Remitente:', venta.remitente),
              pw.SizedBox(height: 8),

              // Valor
              _buildCampo('Valor:', montoFormateado, bold: true),
              pw.SizedBox(height: 15),

              // Destino centrado en negrita
              pw.Center(
                child: pw.Text(
                  'Destino: ${venta.destinoLegible}',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 15),

              // Línea separadora
              pw.Divider(thickness: 1),

              pw.SizedBox(height: 10),

              // Usuario que generó la venta
              pw.Text(
                'Generado por:',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                venta.usuarioNombre,
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          );
        },
      ),
    );

    // Imprimir o compartir el PDF
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'ticket_venta_${venta.numeroBoleta}.pdf',
      format: PdfPageFormat(anchoPapel, alturaPapel),
    );
  }

  /// Construye la marca de cinta con borde segmentado
  pw.Widget _buildMarcaCinta() {
    // Opacidad del 60% = 0.6 * 255 = 153 en hexadecimal = 0x99
    return pw.Container(
      margin: pw.EdgeInsets.symmetric(horizontal: 2),
      padding: pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
          color: PdfColor.fromInt(0x99000000), // Negro con 60% opacidad
          width: 2,
        ),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Center(
        child: pw.Text(
          '^COLOCAR CINTA AQUÍ^',
          style: pw.TextStyle(
            fontSize: 8,
            color: PdfColor.fromInt(0x99000000), // Negro con 60% opacidad
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ),
    );
  }

  /// Construye un campo con etiqueta y valor
  pw.Widget _buildCampo(String etiqueta, String valor, {bool bold = false}) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          width: 100,
          child: pw.Text(
            etiqueta,
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            valor,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }

  /// Genera un PDF sin imprimirlo (solo para guardar)
  Future<List<int>> generarPdfVentaBytes(Venta venta) async {
    final pdf = pw.Document();

    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm', 'es_CL');
    final fechaFormateada = formatoFecha.format(venta.fecha);

    final formatoMoneda = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
    );
    final montoFormateado = formatoMoneda.format(venta.monto);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(anchoPapel, alturaPapel),
        margin: pw.EdgeInsets.all(10),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Suray',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'Cargo',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  pw.Container(
                    padding: pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      border: pw.Border.all(
                        color: PdfColors.black,
                        width: 2,
                      ),
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text(
                          'RUT: 76.334.380-4',
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'N° Transacción',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          venta.numeroBoleta,
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 15),
              pw.Divider(thickness: 1),
              pw.SizedBox(height: 10),
              _buildCampo('Fecha:', fechaFormateada),
              pw.SizedBox(height: 8),
              _buildCampo('Item:', '${venta.item}/${venta.cantidad}'),
              pw.SizedBox(height: 8),
              _buildCampo('Destinatario:', venta.destinatario),
              pw.SizedBox(height: 8),
              _buildCampo('Remitente:', venta.remitente),
              pw.SizedBox(height: 8),
              _buildCampo('Valor:', montoFormateado, bold: true),
              pw.SizedBox(height: 15),
              pw.Center(
                child: pw.Text(
                  'Destino: ${venta.destinoLegible}',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 15),
              pw.Divider(thickness: 1),
              pw.SizedBox(height: 10),
              pw.Text(
                'Generado por:',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                venta.usuarioNombre,
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  /// Genera un PDF de cierre de caja con formato de ticket térmico de 80mm
  Future<void> generarPdfCierreCaja({
    required DateTime fecha,
    required double totalEfectivo,
    required double totalTarjeta,
    required double totalGeneral,
    required int cantidadVentasEfectivo,
    required int cantidadVentasTarjeta,
    required String usuarioNombre,
  }) async {
    final pdf = pw.Document();

    // Formato de fecha
    final formatoFecha = DateFormat('dd/MM/yyyy', 'es_CL');
    final fechaFormateada = formatoFecha.format(fecha);
    final formatoHora = DateFormat('HH:mm', 'es_CL');
    final horaFormateada = formatoHora.format(DateTime.now());

    // Formato de moneda
    final formatoMoneda = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
    );

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(anchoPapel, alturaPapel),
        margin: pw.EdgeInsets.all(10),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Encabezado: Suray Cargo y RUT centrados
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'Suray Cargo',
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'RUT: 76334380-4',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 15),

              // Título del documento
              pw.Center(
                child: pw.Text(
                  'CIERRE DE CAJA',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),

              pw.SizedBox(height: 10),

              // Línea separadora
              pw.Divider(thickness: 1),

              pw.SizedBox(height: 10),

              // Fecha del cierre
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Fecha:',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    fechaFormateada,
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
              pw.SizedBox(height: 5),

              // Hora del cierre
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Hora:',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    horaFormateada,
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),

              pw.SizedBox(height: 15),

              // Sección de Efectivo
              pw.Text(
                'EFECTIVO',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Cantidad de ventas:',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.Text(
                    cantidadVentasEfectivo.toString(),
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
              pw.SizedBox(height: 3),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Total:',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    formatoMoneda.format(totalEfectivo),
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 15),

              // Sección de Tarjeta
              pw.Text(
                'TARJETA',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Cantidad de ventas:',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.Text(
                    cantidadVentasTarjeta.toString(),
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
              pw.SizedBox(height: 3),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Total:',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    formatoMoneda.format(totalTarjeta),
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 15),

              // Línea separadora
              pw.Divider(thickness: 2),

              pw.SizedBox(height: 10),

              // Total General
              pw.Center(
                child: pw.Text(
                  'TOTAL GENERAL',
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Center(
                child: pw.Text(
                  formatoMoneda.format(totalGeneral),
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Center(
                child: pw.Text(
                  'Total de ventas: ${cantidadVentasEfectivo + cantidadVentasTarjeta}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ),

              pw.SizedBox(height: 15),

              // Línea separadora
              pw.Divider(thickness: 1),

              pw.SizedBox(height: 10),

              // Usuario que generó el cierre
              pw.Text(
                'Generado por:',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Text(usuarioNombre, style: const pw.TextStyle(fontSize: 10)),
            ],
          );
        },
      ),
    );

    // Imprimir o compartir el PDF
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'cierre_caja_$fechaFormateada.pdf',
      format: PdfPageFormat(anchoPapel, alturaPapel),
    );
  }
}

import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import '../models/venta.dart';

class PdfService {
  // Ancho de papel térmico de 80mm en puntos (1mm = 2.83465 puntos)
  static const double anchoPapel = 80 * 2.83465; // ~227 puntos
  static const double alturaPapel = 842; // Altura estándar (ajustable)

  // Cache estático del logo para evitar cargar desde assets en cada impresión
  static Uint8List? _logoCache;

  /// Precarga el logo en memoria. Llamar al inicio de la app para impresiones más rápidas.
  static Future<void> precalentar() async {
    if (_logoCache != null) return;
    try {
      final bytes = await rootBundle.load('assets/logo/suraycargo.png');
      _logoCache = bytes.buffer.asUint8List();
    } catch (_) {
      _logoCache = null;
    }
  }

  /// Obtiene el logo desde cache o lo carga si no está en cache
  static Future<pw.ImageProvider?> _obtenerLogo() async {
    if (_logoCache == null) {
      await precalentar();
    }
    return _logoCache != null ? pw.MemoryImage(_logoCache!) : null;
  }

  /// Genera un PDF con una página por cada paquete (cantidad).
  /// Cada ticket muestra N/total pero NO los artículos individuales.
  Future<void> generarPdfVenta(Venta venta) async {
    final pdf = pw.Document();

    final logoImage = await _obtenerLogo();
    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm', 'es_CL');
    final fechaFormateada = formatoFecha.format(venta.fecha);
    final montoFormateado =
        '\$${NumberFormat('#,##0', 'es_CL').format(venta.monto)}';
    final cantidadInt = int.tryParse(venta.cantidad) ?? 1;

    for (int i = 1; i <= cantidadInt; i++) {
      final itemNumero = i;
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(anchoPapel, alturaPapel),
          margin: pw.EdgeInsets.zero,
          build: (pw.Context context) {
            return _buildPaginaTicket(
              logoImage: logoImage,
              venta: venta,
              fechaFormateada: fechaFormateada,
              montoFormateado: montoFormateado,
              itemNumero: itemNumero,
            );
          },
        ),
      );
    }

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'ticket_venta_${venta.numeroBoleta}.pdf',
      format: PdfPageFormat(anchoPapel, alturaPapel),
    );
  }

  /// Construye el contenido de una página de ticket para el paquete [itemNumero]/[venta.cantidad]
  pw.Widget _buildPaginaTicket({
    required pw.ImageProvider? logoImage,
    required Venta venta,
    required String fechaFormateada,
    required String montoFormateado,
    required int itemNumero,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // ── Marca de cinta superior ─────────────────────────────
        _buildMarcaCinta(),

        // ── Contenido con márgenes ──────────────────────────────
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 10),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(height: 8),

              // Encabezado: Logo + Destino (izq) | N° Transacción (der)
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  // Izquierda: logo reducido + destino apilados
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (logoImage != null)
                        pw.Image(logoImage,
                            width: 63, height: 35, fit: pw.BoxFit.contain)
                      else
                        pw.SizedBox(width: 63, height: 35),
                      pw.SizedBox(height: 6),
                      pw.Container(
                        padding: pw.EdgeInsets.symmetric(
                            horizontal: 5.75, vertical: 3.45),
                        decoration: pw.BoxDecoration(
                          color: PdfColors.white,
                          border:
                              pw.Border.all(color: PdfColors.black, width: 1.15),
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Text(
                          'Destino: ${venta.destinoLegible}',
                          style: pw.TextStyle(
                              fontSize: 6.33,
                              fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  // Derecha: N° Transacción con margen derecho
                  pw.Container(
                    margin: const pw.EdgeInsets.only(right: 6),
                    padding:
                        pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      border: pw.Border.all(color: PdfColors.black, width: 2),
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text('RUT: 76.334.380-4',
                            style: pw.TextStyle(
                                fontSize: 9,
                                fontWeight: pw.FontWeight.bold)),
                        pw.SizedBox(height: 4),
                        pw.Text('N° Transacción',
                            style: pw.TextStyle(
                                fontSize: 8,
                                fontWeight: pw.FontWeight.bold)),
                        pw.Text(venta.numeroBoleta,
                            style: pw.TextStyle(
                                fontSize: 14,
                                fontWeight: pw.FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 10),
              pw.Divider(thickness: 1),
              pw.SizedBox(height: 10),

              _buildCampo('Fecha:', fechaFormateada),
              pw.SizedBox(height: 8),
              // Muestra N/total — NO lista los artículos individuales
              _buildCampo('Item:', '$itemNumero/${venta.cantidad}'),
              pw.SizedBox(height: 8),
              _buildCampo('Destinatario:', venta.destinatario),
              pw.SizedBox(height: 8),
              _buildCampo('Remitente:', venta.remitente),
              pw.SizedBox(height: 8),

              pw.Divider(thickness: 1),
              pw.SizedBox(height: 6),

              _buildCampo('Vendedor:', venta.usuarioNombre),
              pw.SizedBox(height: 8),
              _buildCampo('Valor:', montoFormateado, bold: true),

              pw.SizedBox(height: 8),
            ],
          ),
        ),

        // ── Marca de cinta inferior ─────────────────────────────
        _buildMarcaCinta(),
      ],
    );
  }

  /// Construye la marca de cinta con borde segmentado (línea de corte) al 50% de opacidad
  pw.Widget _buildMarcaCinta() {
    const color = PdfColor(0, 0, 0, 0.5); // negro al 50% de opacidad
    const dash = 3.5;
    const gap = 2.5;

    return pw.SizedBox(
      height: 20,
      child: pw.CustomPaint(
        painter: (canvas, size) {
          canvas.setStrokeColor(color);
          canvas.setLineWidth(0.9);

          final w = size.x;
          final h = size.y;

          // Borde superior (y = h - 0.5 en coords PDF: origen abajo-izquierda)
          double pos = 0;
          while (pos < w) {
            final end = pos + dash > w ? w : pos + dash;
            canvas.moveTo(pos, h - 0.5);
            canvas.lineTo(end, h - 0.5);
            pos += dash + gap;
          }

          // Borde inferior (y = 0.5)
          pos = 0;
          while (pos < w) {
            final end = pos + dash > w ? w : pos + dash;
            canvas.moveTo(pos, 0.5);
            canvas.lineTo(end, 0.5);
            pos += dash + gap;
          }

          // Borde izquierdo (x = 0.5)
          pos = 0;
          while (pos < h) {
            final end = pos + dash > h ? h : pos + dash;
            canvas.moveTo(0.5, pos);
            canvas.lineTo(0.5, end);
            pos += dash + gap;
          }

          // Borde derecho (x = w - 0.5)
          pos = 0;
          while (pos < h) {
            final end = pos + dash > h ? h : pos + dash;
            canvas.moveTo(w - 0.5, pos);
            canvas.lineTo(w - 0.5, end);
            pos += dash + gap;
          }

          canvas.strokePath();
        },
        child: pw.Center(
          child: pw.Text(
            'COLOCAR CINTA AQUÍ',
            style: pw.TextStyle(
              fontSize: 7,
              color: color,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 1.2,
            ),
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
            style:
                pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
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

  /// Genera bytes de PDF sin imprimirlo (para guardar/reimprimir).
  /// También genera una página por paquete.
  Future<List<int>> generarPdfVentaBytes(Venta venta) async {
    final pdf = pw.Document();

    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm', 'es_CL');
    final fechaFormateada = formatoFecha.format(venta.fecha);
    final montoFormateado =
        '\$${NumberFormat('#,##0', 'es_CL').format(venta.monto)}';
    final logoImage = await _obtenerLogo();
    final cantidadInt = int.tryParse(venta.cantidad) ?? 1;

    for (int i = 1; i <= cantidadInt; i++) {
      final itemNumero = i;
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(anchoPapel, alturaPapel),
          margin: pw.EdgeInsets.zero,
          build: (pw.Context context) {
            return _buildPaginaTicket(
              logoImage: logoImage,
              venta: venta,
              fechaFormateada: fechaFormateada,
              montoFormateado: montoFormateado,
              itemNumero: itemNumero,
            );
          },
        ),
      );
    }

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

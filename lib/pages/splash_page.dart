import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import '../services/pdf_service.dart';
import '../main.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  double _progress = 0.0;
  String _statusText = 'Iniciando...'; 
  late final AnimationController _entryCtrl;
  late final Animation<double> _logoFade;
  late final Animation<Offset> _logoSlide;

  static const Color _navy = Color(0xFF1E2A5E);
  static const Color _navyLight = Color(0xFF2D3F8C);
  static const Color _accent = Color(0xFF4ECDC4);

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _logoFade =
        CurvedAnimation(parent: _entryCtrl, curve: Curves.easeIn);
    _logoSlide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));
    _entryCtrl.forward();
    _inicializar();
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    super.dispose();
  }

  Future<void> _setProgress(double value, String text,
      {int delayMs = 80}) async {
    if (!mounted) return;
    setState(() {
      _progress = value;
      _statusText = text;
    });
    await Future.delayed(Duration(milliseconds: delayMs));
  }

  Future<void> _inicializar() async {
    // Esperar que el logo anime antes de iniciar carga
    await Future.delayed(const Duration(milliseconds: 450));

    await _setProgress(0.20, 'Cargando logo para impresión...', delayMs: 60);
    await PdfService.precalentar();

    await _setProgress(0.50, 'Preparando motor PDF...', delayMs: 60);
    await _calentarMotorPdf();

    await _setProgress(0.80, 'Configurando servicios...', delayMs: 120);

    await _setProgress(1.0, 'Listo', delayMs: 350);

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const HomePage(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  /// Crea un documento PDF mínimo para inicializar el motor y evitar
  /// el retraso en la primera impresión real.
  Future<void> _calentarMotorPdf() async {
    try {
      final doc = pw.Document();
      doc.addPage(pw.Page(build: (_) => pw.SizedBox()));
      await doc.save();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_navy, _navyLight, Color(0xFF1A3A5C)],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 56),
            child: Column(
              children: [
                const Spacer(flex: 3),

                // ── Logo animado ────────────────────────────────────────
                FadeTransition(
                  opacity: _logoFade,
                  child: SlideTransition(
                    position: _logoSlide,
                    child: Column(
                      children: [
                        // Círculo decorativo detrás del logo
                        Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                          child: Center(
                            child: Container(
                              width: 130,
                              height: 130,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.08),
                              ),
                              child: Center(
                                child: Image.asset(
                                  'assets/logo/logo.png',
                                  width: 110,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Text(
                                    'SC',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 48,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        const Text(
                          'Suray Cargo',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Sistema de Control de Envíos',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 13,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(flex: 3),

                // ── Barra de progreso ───────────────────────────────────
                FadeTransition(
                  opacity: _logoFade,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Porcentaje
                      Align(
                        alignment: Alignment.centerRight,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: _progress),
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                          builder: (_, value, __) => Text(
                            '${(value * 100).toInt()}%',
                            style: TextStyle(
                              color: _accent.withValues(alpha: 0.9),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Barra
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: _progress),
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                          builder: (_, value, __) => LinearProgressIndicator(
                            value: value,
                            minHeight: 5,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.10),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              _accent,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Texto de estado
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Text(
                          _statusText,
                          key: ValueKey(_statusText),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 12,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 48),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

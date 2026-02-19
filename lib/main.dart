import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'pages/splash_page.dart';
import 'pages/login_page.dart';
import 'pages/venta_page.dart';
import 'pages/cierre_caja_page.dart';
import 'pages/buscar_envio_page.dart';
import 'pages/auditoria_page.dart';
import 'pages/usuarios_page.dart';
import 'pages/respaldos_page.dart';
import 'pages/reimprimir_page.dart';
import 'pages/anular_venta_page.dart';
import 'pages/historico_cierres_page.dart';
import 'services/usuarios_service.dart';

void main() {
  runApp(const SurayCargoApp());
}

class SurayCargoApp extends StatelessWidget {
  const SurayCargoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Suray Cargo',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('es', 'CL'), Locale('es', '')],
      locale: const Locale('es', 'CL'),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const SplashPage(),
      routes: {
        '/login': (context) => const LoginPage(),
        '/home': (context) => const HomePage(),
      },
    );
  }
}

// Widget para verificar si el usuario está autenticado
class AuthChecker extends StatefulWidget {
  const AuthChecker({super.key});

  @override
  State<AuthChecker> createState() => _AuthCheckerState();
}

class _AuthCheckerState extends State<AuthChecker> {
  bool _isLoading = true;
  bool _isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

    setState(() {
      _isLoggedIn = isLoggedIn;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return _isLoggedIn ? const HomePage() : const LoginPage();
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  bool _esAdmin = false;
  bool _isLoadingAdmin = true;
  final UsuariosService _usuariosService = UsuariosService();
  final GlobalKey<VentaPageState> _ventaPageKey = GlobalKey<VentaPageState>();

  @override
  void initState() {
    super.initState();
    _verificarAdmin();
  }

  Future<void> _verificarAdmin() async {
    final esAdmin = await _usuariosService.esUsuarioAdmin();
    setState(() {
      _esAdmin = esAdmin;
      _isLoadingAdmin = false;
    });
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    Navigator.pop(context); // Cerrar el drawer después de seleccionar
  }

  Future<void> _cerrarSesion() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar Sesión'),
        content: const Text('¿Estás seguro de que deseas cerrar sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Cerrar Sesión'),
          ),
        ],
      ),
    );

    if (confirmar == true && mounted) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', false);
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingAdmin) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Construir la lista de páginas dinámicamente
    final List<Widget> pages = [
      VentaPage(key: _ventaPageKey),
      const CierreCajaPage(),
      const BuscarEnvioPage(),
      const ReimprimirPage(),
      const AnularVentaPage(),
      const HistoricoCierresPage(),
      if (_esAdmin) const AuditoriaPage(),
      if (_esAdmin) const UsuariosPage(),
      if (_esAdmin) const RespaldosPage(),
    ];

    final List<String> titulos = [
      'Registro de Ventas',
      'Cierre de Caja',
      'Buscar Envío',
      'Reimprimir',
      'Anular Venta',
      'Histórico de Cierres',
      if (_esAdmin) 'Auditoría',
      if (_esAdmin) 'Usuarios',
      if (_esAdmin) 'Respaldos',
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(titulos[_selectedIndex]),
        actions: [
          if (_selectedIndex == 0) // Solo mostrar en página de ventas
            IconButton(
              icon: const Text(
                'D',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              tooltip: 'Rellenar datos de prueba',
              onPressed: () {
                _ventaPageKey.currentState?.rellenarDatosDebug();
              },
            ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: Colors.blue.shade700),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_cart, size: 48, color: Colors.white),
                  const SizedBox(height: 12),
                  const Text(
                    'Suray Cargo',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Sistema de Gestión',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: Icon(
                Icons.point_of_sale,
                color: _selectedIndex == 0 ? Colors.blue.shade700 : null,
              ),
              title: const Text('Registro de Ventas'),
              selected: _selectedIndex == 0,
              selectedTileColor: Colors.blue.shade50,
              onTap: () => _onItemTapped(0),
            ),
            ListTile(
              leading: Icon(
                Icons.assessment,
                color: _selectedIndex == 1 ? Colors.blue.shade700 : null,
              ),
              title: const Text('Cierre de Caja'),
              selected: _selectedIndex == 1,
              selectedTileColor: Colors.blue.shade50,
              onTap: () => _onItemTapped(1),
            ),
            ListTile(
              leading: Icon(
                Icons.search,
                color: _selectedIndex == 2 ? Colors.blue.shade700 : null,
              ),
              title: const Text('Buscar Envío'),
              selected: _selectedIndex == 2,
              selectedTileColor: Colors.blue.shade50,
              onTap: () => _onItemTapped(2),
            ),
            ListTile(
              leading: Icon(
                Icons.print,
                color: _selectedIndex == 3 ? Colors.blue.shade700 : null,
              ),
              title: const Text('Reimprimir'),
              selected: _selectedIndex == 3,
              selectedTileColor: Colors.blue.shade50,
              onTap: () => _onItemTapped(3),
            ),
            ListTile(
              leading: Icon(
                Icons.cancel,
                color: _selectedIndex == 4 ? Colors.blue.shade700 : null,
              ),
              title: const Text('Anular Venta'),
              selected: _selectedIndex == 4,
              selectedTileColor: Colors.blue.shade50,
              onTap: () => _onItemTapped(4),
            ),
            ListTile(
              leading: Icon(
                Icons.history,
                color: _selectedIndex == 5 ? Colors.blue.shade700 : null,
              ),
              title: const Text('Histórico de Cierres'),
              selected: _selectedIndex == 5,
              selectedTileColor: Colors.blue.shade50,
              onTap: () => _onItemTapped(5),
            ),
            if (_esAdmin) ...[
              const Divider(),
              ListTile(
                leading: Icon(
                  Icons.bar_chart,
                  color: _selectedIndex == 6 ? Colors.blue.shade700 : null,
                ),
                title: const Text('Auditoría'),
                selected: _selectedIndex == 6,
                selectedTileColor: Colors.blue.shade50,
                onTap: () => _onItemTapped(6),
              ),
              ListTile(
                leading: Icon(
                  Icons.people,
                  color: _selectedIndex == 7 ? Colors.blue.shade700 : null,
                ),
                title: const Text('Usuarios'),
                selected: _selectedIndex == 7,
                selectedTileColor: Colors.blue.shade50,
                onTap: () => _onItemTapped(7),
              ),
              ListTile(
                leading: Icon(
                  Icons.backup,
                  color: _selectedIndex == 8 ? Colors.blue.shade700 : null,
                ),
                title: const Text('Respaldos'),
                selected: _selectedIndex == 8,
                selectedTileColor: Colors.blue.shade50,
                onTap: () => _onItemTapped(8),
              ),
            ],
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text(
                'Cerrar Sesión',
                style: TextStyle(color: Colors.red),
              ),
              onTap: _cerrarSesion,
            ),
          ],
        ),
      ),
      body: pages[_selectedIndex],
    );
  }
}

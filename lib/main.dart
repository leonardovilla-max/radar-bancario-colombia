
import 'package:material_ui/material_ui.dart';
import 'screens/cdt_screen.dart';
import 'screens/directory_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Radar Bancario Colombia',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF123B65),
        ),
        scaffoldBackgroundColor: const Color(0xFFF1F5F9),
      ),
      home: const RadarHome(),
    );
  }
}

class RadarHome extends StatelessWidget {
  const RadarHome({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF123B65),
        foregroundColor: Colors.white,
        title: const Text('Radar Bancario Colombia'),
        centerTitle: true,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Icon(
                Icons.shield_outlined,
                size: 72,
                color: Color(0xFF123B65),
              ),
              const SizedBox(height: 12),
              const Text(
                'Protege tus ahorros',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Directorio financiero conectado.\n'
                        'Indicadores de riesgo pendientes de evaluación.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              menu(
                context,
                Icons.account_balance,
                '¿Cómo está mi banco?',
                'Consulta el directorio de entidades financieras',
                pantalla: const DirectoryScreen(),
              ),

              menu(
                context,
                Icons.percent,
                'Tasas de interés CDT',
                'Consulta y compara las tasas oficiales',
                pantalla: const CdtScreen(),
              ),

              menu(
                context,
                Icons.calculate,
                '¿Cuánto dinero ganaré?',
                'Calcula los intereses de tus ahorros',
              ),

              menu(
                context,
                Icons.notifications_active,
                'Mis alertas',
                'Consulta advertencias y vencimientos',
              ),

              menu(
                context,
                Icons.verified_user,
                'Protección Fogafín',
                'Conoce la cobertura de tus ahorros',
              ),

              const SizedBox(height: 20),
              const Text(
                'Versión 0.3 - Prototipo de desarrollo',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget menu(
      BuildContext context,
      IconData icon,
      String title,
      String subtitle, {
        Widget? pantalla,
      }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      color: Colors.white,
      child: ListTile(
        contentPadding: const EdgeInsets.all(18),
        leading: Icon(
          icon,
          size: 36,
          color: const Color(0xFF123B65),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 16),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => pantalla ??
                  Scaffold(
                    appBar: AppBar(
                      title: Text(title),
                      backgroundColor:
                      const Color(0xFF123B65),
                      foregroundColor: Colors.white,
                    ),
                    body: const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Módulo en desarrollo.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 24),
                        ),
                      ),
                    ),
                  ),
            ),
          );
        },
      ),
    );
  }
}

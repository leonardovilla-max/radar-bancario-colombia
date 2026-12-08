
import 'package:material_ui/material_ui.dart';
import '../services/bank_service.dart';

class CdtScreen extends StatefulWidget {
  const CdtScreen({super.key});

  @override
  State<CdtScreen> createState() => _CdtScreenState();
}

class _CdtScreenState extends State<CdtScreen> {
  List<Map<String, dynamic>> datos = [];

  String banco = 'Todos';
  String plazo = 'Todos';
  String error = '';
  bool cargando = true;
  bool mayorPrimero = true;

  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  Future<void> cargarDatos() async {
    setState(() {
      cargando = true;
      error = '';
    });

    try {
      final resultado = await BankService.obtenerTasasCDT();

      if (!mounted) return;

      setState(() {
        datos = resultado;
        banco = 'Todos';
        plazo = 'Todos';
        cargando = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString();
        cargando = false;
      });
    }
  }

  double? tasa(Map<String, dynamic> registro) {
    return double.tryParse(
      registro['tasa'].toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bancos = datos
        .map((e) => e['nombreentidad'].toString())
        .toSet()
        .toList()
      ..sort();

    final registrosOrdenados = [...datos]
      ..sort((a, b) =>
          (int.tryParse(a['subcuenta'].toString()) ?? 0)
              .compareTo(
              int.tryParse(b['subcuenta'].toString()) ?? 0));

    final plazos = registrosOrdenados
        .map((e) => e['descripcion'].toString())
        .toSet()
        .toList();

    final resultados = datos.where((e) {
      return (banco == 'Todos' ||
          e['nombreentidad'] == banco) &&
          (plazo == 'Todos' ||
              e['descripcion'] == plazo);
    }).toList();

    resultados.sort((a, b) {
      final x = tasa(a);
      final y = tasa(b);

      if (x == null && y == null) return 0;
      if (x == null) return 1;
      if (y == null) return -1;

      return mayorPrimero
          ? y.compareTo(x)
          : x.compareTo(y);
    });

    final fecha = datos.isEmpty
        ? 'No disponible'
        : datos.first['fechacorte']
        .toString()
        .split('T')
        .first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasas de CDT'),
        backgroundColor: const Color(0xFF123B65),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: cargando ? null : cargarDatos,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: cargando
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 20),
            Text(
              'Consultando tasas oficiales...',
              style: TextStyle(fontSize: 20),
            ),
          ],
        ),
      )
          : error.isNotEmpty
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment:
            MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.warning_amber,
                size: 60,
              ),
              const Text(
                'No fue posible consultar las tasas.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22),
              ),
              const SizedBox(height: 12),
              Text(error),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: cargarDatos,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      )
          : Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 800,
          ),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Compara las tasas de CDT',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Fecha de corte: $fecha',
                style: const TextStyle(fontSize: 17),
              ),
              const Text(
                'Fuente: Superintendencia Financiera',
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 12),
              const Text(
                'Tasas reportadas. No constituyen '
                    'ofertas comerciales garantizadas.',
                style: TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 20),
              const Text(
                'Selecciona un banco',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              DropdownButton<String>(
                isExpanded: true,
                value: banco,
                items: ['Todos', ...bancos]
                    .map((e) => DropdownMenuItem(
                  value: e,
                  child: Text(
                    e,
                    overflow:
                    TextOverflow.ellipsis,
                  ),
                ))
                    .toList(),
                onChanged: (v) {
                  setState(() => banco = v!);
                },
              ),
              const SizedBox(height: 16),
              const Text(
                'Selecciona el plazo',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              DropdownButton<String>(
                isExpanded: true,
                value: plazo,
                items: ['Todos', ...plazos]
                    .map((e) => DropdownMenuItem(
                  value: e,
                  child: Text(
                    e,
                    overflow:
                    TextOverflow.ellipsis,
                  ),
                ))
                    .toList(),
                onChanged: (v) {
                  setState(() => plazo = v!);
                },
              ),
              SwitchListTile(
                title: const Text(
                  'Mayor tasa primero',
                  style: TextStyle(fontSize: 18),
                ),
                value: mayorPrimero,
                onChanged: (v) {
                  setState(() => mayorPrimero = v);
                },
              ),
              const Divider(),
              Text(
                '${resultados.length} resultados',
                style: const TextStyle(fontSize: 17),
              ),
              const SizedBox(height: 12),
              if (resultados.isEmpty)
                const Text(
                  'No hay tasas reportadas para '
                      'esta selección.',
                  style: TextStyle(fontSize: 20),
                ),
              ...resultados.map((e) {
                final valor = tasa(e);

                return Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(
                    bottom: 12,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          e['nombreentidad'].toString(),
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          valor == null
                              ? 'No disponible'
                              : '${valor.toStringAsFixed(2).replaceAll('.', ',')} % E.A.',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF123B65),
                          ),
                        ),
                        Text(
                          e['descripcion'].toString(),
                          style: const TextStyle(
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

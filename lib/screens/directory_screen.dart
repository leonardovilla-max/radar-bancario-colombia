
import 'package:material_ui/material_ui.dart';
import '../services/bank_directory.dart';

class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({super.key});

  @override
  State<DirectoryScreen> createState() =>
      _DirectoryScreenState();
}

class _DirectoryScreenState
    extends State<DirectoryScreen> {
  List<Map<String, dynamic>> entidades = [];

  bool cargando = true;
  String? error;
  String filtro = 'Todas';

  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  Future<void> cargarDatos() async {
    setState(() {
      cargando = true;
      error = null;
    });

    try {
      final datos =
      await BankDirectory.obtenerDirectorio();

      if (!mounted) return;

      setState(() {
        entidades = datos;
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

  @override
  Widget build(BuildContext context) {
    final coincidencias = entidades.where(
          (e) => e['coincidencia_fogafin'] == true,
    ).length;

    final pendientes =
        entidades.length - coincidencias;

    final vigentes = entidades.isNotEmpty &&
        entidades.every(
              (e) => e['datos_fogafin_vigentes'] == true,
        );

    final visibles = entidades.where((e) {
      if (filtro == 'Coincidencias') {
        return e['coincidencia_fogafin'] == true;
      }

      if (filtro == 'Pendientes') {
        return e['coincidencia_fogafin'] != true;
      }

      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Directorio financiero'),
        backgroundColor: const Color(0xFF102A43),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: cargando ? null : cargarDatos,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: cargando
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : error != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'No fue posible consultar los datos',
                style: TextStyle(fontSize: 22),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(error!),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: cargarDatos,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      )
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cruce de fuentes oficiales',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Total de registros: ${entidades.length}',
                  style: const TextStyle(
                    fontSize: 20,
                  ),
                ),
                Text(
                  'Coincidencias: $coincidencias',
                  style: const TextStyle(
                    fontSize: 19,
                  ),
                ),
                Text(
                  'Pendientes: $pendientes',
                  style: const TextStyle(
                    fontSize: 19,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  vigentes
                      ? 'Datos de Fogafín vigentes'
                      : 'Datos sin confirmar o desactualizados',
                  style: const TextStyle(
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Diagnóstico de coincidencias. '
                      'No representa una evaluación '
                      'de salud financiera.',
                  style: TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 12),
                DropdownButton<String>(
                  value: filtro,
                  isExpanded: true,
                  items: [
                    'Todas',
                    'Coincidencias',
                    'Pendientes',
                  ].map((opcion) {
                    return DropdownMenuItem(
                      value: opcion,
                      child: Text(
                        opcion,
                        style: const TextStyle(
                          fontSize: 19,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (valor) {
                    if (valor == null) return;

                    setState(() {
                      filtro = valor;
                    });
                  },
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: visibles.isEmpty
                ? const Center(
              child: Text(
                'No hay registros para mostrar',
              ),
            )
                : ListView.builder(
              padding:
              const EdgeInsets.all(12),
              itemCount: visibles.length,
              itemBuilder: (context, index) {
                final entidad =
                visibles[index];

                final coincidencia =
                    entidad[
                    'coincidencia_fogafin'] ==
                        true;

                final vigente =
                    entidad[
                    'datos_fogafin_vigentes'] ==
                        true;

                final fecha = DateTime.tryParse(
                  entidad['ultimo_reporte']
                      .toString(),
                );

                final fechaTexto = fecha == null
                    ? 'No disponible'
                    : '${fecha.day.toString().padLeft(2, '0')}/'
                    '${fecha.month.toString().padLeft(2, '0')}/'
                    '${fecha.year}';

                return Card(
                  margin:
                  const EdgeInsets.only(
                    bottom: 12,
                  ),
                  child: Padding(
                    padding:
                    const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          entidad['nombreentidad']
                              .toString(),
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight:
                            FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          entidad['categoria']
                              .toString(),
                          style: const TextStyle(
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              coincidencia && vigente
                                  ? Icons.check_circle
                                  : Icons.info_outline,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                entidad[
                                'estado_verificacion']
                                    .toString(),
                                style:
                                const TextStyle(
                                  fontSize: 17,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Código: '
                              '${entidad['tipoentidad']}:'
                              '${entidad['codigoentidad']}',
                        ),
                        Text(
                          'Último reporte CDT: '
                              '$fechaTexto',
                          style: const TextStyle(
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Salud financiera: Sin evaluar',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

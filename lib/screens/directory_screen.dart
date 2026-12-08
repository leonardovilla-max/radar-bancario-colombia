import 'package:material_ui/material_ui.dart';
import '../services/bank_directory.dart';
import '../services/solvency_service.dart';
import '../services/financial_indicators_service.dart';

class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({super.key});

  @override
  State<DirectoryScreen> createState() =>
      _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  List<Map<String, dynamic>> entidades = [];

  bool cargando = true;
  String? error;
  String? errorSolvencia;
  String? errorCartera;
  String filtro = 'Todas';

  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  String formatoFecha(dynamic valor) {
    final fecha = DateTime.tryParse(valor.toString());

    if (fecha == null) return 'No disponible';

    return '${fecha.day.toString().padLeft(2, '0')}/'
        '${fecha.month.toString().padLeft(2, '0')}/'
        '${fecha.year}';
  }

  String porcentaje(dynamic valor) {
    if (valor is! num) return 'No disponible';

    return '${valor.toStringAsFixed(2).replaceAll('.', ',')} %';
  }

  Future<void> cargarDatos() async {
    setState(() {
      cargando = true;
      error = null;
      errorSolvencia = null;
      errorCartera = null;
    });

    try {
      final datos = await BankDirectory.obtenerDirectorio();

      List<Map<String, dynamic>> solvencia = [];
      String? falloSolvencia;

      try {
        solvencia =
        await SolvencyService.obtenerSolvenciaActual();
      } catch (e) {
        falloSolvencia = e.toString();
      }

      List<Map<String, dynamic>> cartera = [];
      String? falloCartera;
      try {
        cartera = await FinancialIndicatorsService.obtenerIndicadoresActuales();
      } catch (e) {
        falloCartera = e.toString();
      }
      final mapaCartera = {
        for (final registro in cartera)
          registro['identificador'].toString(): registro,
      };

      final mapaSolvencia = {
        for (final registro in solvencia)
          registro['identificador'].toString(): registro,
      };

      final resultado = datos.map((entidad) {
        final codigo = entidad['identificador'].toString();

        final registro = mapaSolvencia[codigo];

        return <String, dynamic>{
          ...entidad,
          'cartera': mapaCartera[codigo],
          'solvencia_basica': registro?['solvencia_basica'],
          'solvencia_total': registro?['solvencia_total'],
          'fecha_solvencia': registro?['fecha'],
          'antiguedad_solvencia':
          registro?['antiguedad_dias'],
          'solvencia_completa':
          registro?['datos_completos'] == true,
        };
      }).toList();

      if (!mounted) return;

      setState(() {
        entidades = resultado;
        errorSolvencia = falloSolvencia;
        errorCartera = falloCartera;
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

  void abrirHistorico(Map<String, dynamic> entidad) {
    final tipo = int.tryParse(
      entidad['tipoentidad'].toString(),
    );

    final codigo = int.tryParse(
      entidad['codigoentidad'].toString(),
    );

    if (tipo == null || codigo == null) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SolvencyHistoryScreen(
          nombre: entidad['nombreentidad'].toString(),
          tipoEntidad: tipo,
          codigoEntidad: codigo,
        ),
      ),
    );
  }

  void abrirHistoricoCartera(Map<String, dynamic> entidad) {
    final tipo = int.tryParse(entidad['tipoentidad'].toString());
    final codigo = int.tryParse(entidad['codigoentidad'].toString());
    if (tipo == null || codigo == null) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => PortfolioHistoryScreen(
        nombre: entidad['nombreentidad'].toString(),
        tipoEntidad: tipo,
        codigoEntidad: codigo,
      ),
    ));
  }

  Widget indicador(String nombre, dynamic valor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          nombre,
          style: const TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 4),
        Text(
          porcentaje(valor),
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: Color(0xFF102A43),
          ),
        ),
      ],
    );
  }

  Widget tarjetaEntidad(Map<String, dynamic> entidad) {
    final coincidencia =
        entidad['coincidencia_fogafin'] == true;

    final vigente =
        entidad['datos_fogafin_vigentes'] == true;

    final completa =
        entidad['solvencia_completa'] == true;

    final antiguedad = entidad['antiguedad_solvencia'];
    final cartera = entidad['cartera'] as Map<String, dynamic>?;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entidad['nombreentidad'].toString(),
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              entidad['categoria'].toString(),
              style: const TextStyle(fontSize: 17),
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
                    entidad['estado_verificacion']
                        .toString(),
                    style: const TextStyle(fontSize: 17),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Código: ${entidad['tipoentidad']}:'
                  '${entidad['codigoentidad']}',
            ),
            Text(
              'Último reporte CDT: '
                  '${formatoFecha(entidad['ultimo_reporte'])}',
              style: const TextStyle(fontSize: 16),
            ),
            const Divider(height: 28),
            const Text(
              'SOLVENCIA',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 32,
              runSpacing: 12,
              children: [
                indicador(
                  'Solvencia básica',
                  entidad['solvencia_basica'],
                ),
                indicador(
                  'Solvencia total',
                  entidad['solvencia_total'],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Fecha de corte: '
                  '${formatoFecha(entidad['fecha_solvencia'])}',
              style: const TextStyle(fontSize: 16),
            ),
            Text(
              antiguedad is int && antiguedad >= 0
                  ? 'Antigüedad: $antiguedad días'
                  : 'Antigüedad: No disponible',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              completa
                  ? 'Indicadores disponibles'
                  : 'Información incompleta o no disponible',
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Fuente: Superintendencia Financiera',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => abrirHistorico(entidad),
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Ver histórico de solvencia',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ),
            const Divider(height: 28),
            const Text('CALIDAD DE CARTERA', style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.bold,
            )),
            const SizedBox(height: 12),
            if (cartera == null)
              const Text('Información de cartera no disponible',
                style: TextStyle(fontSize: 17)),
            if (cartera != null) ...[
              Wrap(spacing: 32, runSpacing: 12, children: [
                indicador('Morosidad', cartera['morosidad']),
                indicador('Cobertura por morosidad', cartera['cobertura_morosidad']),
                indicador('Calidad de cartera', cartera['calidad_cartera']),
              ]),
              const SizedBox(height: 12),
              PortfolioMetadata(registro: cartera),
            ],
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: ElevatedButton(
              onPressed: () => abrirHistoricoCartera(entidad),
              child: const Padding(padding: EdgeInsets.all(12),
                child: Text('Ver histórico de cartera', style: TextStyle(fontSize: 18))),
            )),
            for (final grupo in gruposFinancieros.entries) ...[
              const Divider(height: 28),
              Text(grupo.key, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Wrap(spacing: 32, runSpacing: 12, children: [
                for (final campo in grupo.value.entries)
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(campo.value, style: const TextStyle(fontSize: 16)),
                    Text(formatoFinanciero(campo.key, cartera?[campo.key]),
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF102A43))),
                  ]),
              ]),
              Text('Periodo: ${cartera?['periodo'] ?? 'No disponible'}', style: const TextStyle(fontSize: 16)),
              const Text('Fuente: Superintendencia Financiera. Datos preliminares.', style: TextStyle(fontSize: 15)),
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: ElevatedButton(
                onPressed: () {
                  final tipo = int.tryParse(entidad['tipoentidad'].toString());
                  final codigo = int.tryParse(entidad['codigoentidad'].toString());
                  if (tipo == null || codigo == null) return;
                  Navigator.of(context).push(MaterialPageRoute(builder: (context) => PortfolioHistoryScreen(
                    nombre: entidad['nombreentidad'].toString(), tipoEntidad: tipo,
                    codigoEntidad: codigo, grupo: grupo.key)));
                },
                child: Padding(padding: const EdgeInsets.all(12), child: Text('Ver histórico de ${grupo.key.toLowerCase()}', style: const TextStyle(fontSize: 18))),
              )),
            ],
            const Divider(height: 28),
            const Text(
              'Salud financiera: Sin evaluar',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final coincidencias = entidades.where(
          (e) => e['coincidencia_fogafin'] == true,
    ).length;

    final pendientes = entidades.length - coincidencias;

    final conSolvencia = entidades.where(
          (e) => e['solvencia_completa'] == true,
    ).length;

    final conCartera = entidades.where((e) {
      final c = e['cartera'];
      return c is Map && c['morosidad'] != null && c['cobertura_morosidad'] != null;
    }).length;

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
          : ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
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
                  'Total de registros: '
                      '${entidades.length}',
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
                Text(
                  'Con datos de solvencia: '
                      '$conSolvencia de ${entidades.length}',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  vigentes
                      ? 'Datos de Fogafín vigentes'
                      : 'Datos de Fogafín sin confirmar '
                      'o desactualizados',
                  style: const TextStyle(
                    fontSize: 16,
                  ),
                ),
                Text('Con datos de morosidad y cobertura: '
                    '$conCartera de ${entidades.length}',
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                if (errorCartera != null)
                  const Padding(padding: EdgeInsets.only(top: 10),
                    child: Text('No fue posible actualizar la cartera. '
                      'El directorio continúa disponible.', style: TextStyle(fontSize: 17))),
                if (errorSolvencia != null)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text(
                      'No fue posible actualizar '
                          'la solvencia. El directorio '
                          'continúa disponible.',
                      style: TextStyle(fontSize: 17),
                    ),
                  ),
                const SizedBox(height: 10),
                const Text(
                  'Los indicadores de solvencia '
                      'no constituyen por sí solos '
                      'una evaluación de salud financiera.',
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
          if (visibles.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'No hay registros para mostrar',
                ),
              ),
            ),
          ...visibles.map(tarjetaEntidad),
        ],
      ),
    );
  }
}

class SolvencyHistoryScreen extends StatefulWidget {
  final String nombre;
  final int tipoEntidad;
  final int codigoEntidad;

  const SolvencyHistoryScreen({
    super.key,
    required this.nombre,
    required this.tipoEntidad,
    required this.codigoEntidad,
  });

  @override
  State<SolvencyHistoryScreen> createState() =>
      _SolvencyHistoryScreenState();
}

class _SolvencyHistoryScreenState
    extends State<SolvencyHistoryScreen> {
  bool cargando = true;
  String? error;

  List<Map<String, dynamic>> historico = [];

  @override
  void initState() {
    super.initState();
    cargarHistorico();
  }

  Future<void> cargarHistorico() async {
    setState(() {
      cargando = true;
      error = null;
    });

    try {
      final datos = await SolvencyService.obtenerHistorico(
        tipoEntidad: widget.tipoEntidad,
        codigoEntidad: widget.codigoEntidad,
        meses: 24,
      );

      if (!mounted) return;

      setState(() {
        historico = datos;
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

  String formatoFecha(dynamic valor) {
    final fecha = DateTime.tryParse(valor.toString());

    if (fecha == null) return 'No disponible';

    return '${fecha.day.toString().padLeft(2, '0')}/'
        '${fecha.month.toString().padLeft(2, '0')}/'
        '${fecha.year}';
  }

  String porcentaje(dynamic valor) {
    if (valor is! num) return 'No disponible';

    return '${valor.toStringAsFixed(2).replaceAll('.', ',')} %';
  }

  String variacion(String campo, int meses) {
    if (historico.isEmpty) return 'No disponible';

    final actual = historico.first;

    final fechaActual = DateTime.tryParse(
      actual['fecha'].toString(),
    );

    if (fechaActual == null) return 'No disponible';

    final fechaObjetivo = DateTime(
      fechaActual.year,
      fechaActual.month - meses,
      1,
    );

    for (final registro in historico) {
      final fecha = DateTime.tryParse(
        registro['fecha'].toString(),
      );

      if (fecha == null) continue;

      if (fecha.year == fechaObjetivo.year &&
          fecha.month == fechaObjetivo.month) {
        final valorActual = actual[campo];
        final valorAnterior = registro[campo];

        if (valorActual is! num ||
            valorAnterior is! num) {
          return 'No disponible';
        }

        final diferencia = valorActual - valorAnterior;

        final signo = diferencia > 0 ? '+' : '';

        return '$signo'
            '${diferencia.toStringAsFixed(2).replaceAll('.', ',')} pp';
      }
    }

    return 'No disponible';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico de solvencia'),
        backgroundColor: const Color(0xFF102A43),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: cargando ? null : cargarHistorico,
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
                'No fue posible consultar el histórico',
                style: TextStyle(fontSize: 20),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: cargarHistorico,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      )
          : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            widget.nombre,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Periodos disponibles: ${historico.length}',
            style: const TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 16),
          if (historico.isEmpty)
            const Text(
              'No hay información histórica disponible.',
              style: TextStyle(fontSize: 18),
            ),
          if (historico.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'EVOLUCIÓN DE SOLVENCIA',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Último corte: '
                          '${formatoFecha(historico.first['fecha'])}',
                      style: const TextStyle(
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Solvencia total',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    for (final meses in [1, 3, 6, 12])
                      Padding(
                        padding: const EdgeInsets.only(
                          top: 6,
                        ),
                        child: Text(
                          'Variación $meses '
                              '${meses == 1 ? 'mes' : 'meses'}: '
                              '${variacion('solvencia_total', meses)}',
                          style: const TextStyle(
                            fontSize: 18,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    const Text(
                      'Solvencia básica',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    for (final meses in [1, 3, 6, 12])
                      Padding(
                        padding: const EdgeInsets.only(
                          top: 6,
                        ),
                        child: Text(
                          'Variación $meses '
                              '${meses == 1 ? 'mes' : 'meses'}: '
                              '${variacion('solvencia_basica', meses)}',
                          style: const TextStyle(
                            fontSize: 18,
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    const Text(
                      'pp = puntos porcentuales. '
                          'Las variaciones no constituyen '
                          'una alerta de riesgo por sí solas.',
                      style: TextStyle(fontSize: 15),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          const Text(
            'REGISTROS MENSUALES',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          ...historico.map((registro) {
            return Card(
              margin: const EdgeInsets.only(
                bottom: 10,
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatoFecha(registro['fecha']),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Solvencia básica: '
                          '${porcentaje(registro['solvencia_basica'])}',
                      style: const TextStyle(
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      'Solvencia total: '
                          '${porcentaje(registro['solvencia_total'])}',
                      style: const TextStyle(
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          const Text(
            'Fuente: Superintendencia Financiera '
                'de Colombia.',
            style: TextStyle(fontSize: 15),
          ),
        ],
      ),
    );
  }
}

class PortfolioMetadata extends StatelessWidget {
  final Map<String, dynamic> registro;
  const PortfolioMetadata({super.key, required this.registro});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Periodo del archivo: ${registro['periodo'] ?? 'No disponible'}',
        style: const TextStyle(fontSize: 16)),
      Text('Fecha interna: ${registro['fecha_interna'] ?? 'No disponible'}',
        style: const TextStyle(fontSize: 16)),
      Text('Encabezado oficial: ${registro['encabezado_fecha'] ?? 'No disponible'}',
        style: const TextStyle(fontSize: 16)),
      Text(registro['fecha_corte_confirmada'] == true
          ? 'Fecha de corte confirmada'
          : 'Información preliminar: fecha de corte pendiente de confirmar',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      if (registro['datos_completos'] != true)
        const Text('Información incompleta', style: TextStyle(fontSize: 16)),
      if (registro['requiere_revision'] == true)
        const Text('Datos pendientes de revisión', style: TextStyle(fontSize: 16)),
      const Text('Fuente: Superintendencia Financiera de Colombia',
        style: TextStyle(fontSize: 15)),
    ]);
  }
}

class PortfolioHistoryScreen extends StatefulWidget {
  final String nombre;
  final int tipoEntidad;
  final int codigoEntidad;
  final String grupo;
  const PortfolioHistoryScreen({super.key, required this.nombre, this.grupo = 'CARTERA',
    required this.tipoEntidad, required this.codigoEntidad});

  @override
  State<PortfolioHistoryScreen> createState() => _PortfolioHistoryScreenState();
}

class _PortfolioHistoryScreenState extends State<PortfolioHistoryScreen> {
  bool cargando = true;
  String? error;
  List<Map<String, dynamic>> historico = [];

  @override
  void initState() {
    super.initState();
    cargar();
  }

  Future<void> cargar() async {
    setState(() { cargando = true; error = null; });
    try {
      final datos = await FinancialIndicatorsService.obtenerHistorico(
        tipoEntidad: widget.tipoEntidad, codigoEntidad: widget.codigoEntidad, meses: 24);
      if (!mounted) return;
      setState(() { historico = datos; cargando = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { error = e.toString(); cargando = false; });
    }
  }

  Map<String, String> get campos => gruposFinancieros[widget.grupo] ?? const {
    'morosidad': 'Morosidad', 'cobertura_morosidad': 'Cobertura por morosidad',
    'calidad_cartera': 'Calidad de cartera',
  };

  String variacion(String campo, int meses) {
    if (historico.isEmpty) return 'No disponible';
    final actual = historico.first;
    final fecha = DateTime.tryParse('${actual['periodo']}-01');
    if (fecha == null) return 'No disponible';
    final objetivo = FinancialIndicatorsService.formatoPeriodo(DateTime(fecha.year, fecha.month - meses, 1));
    for (final anterior in historico) {
      if (anterior['periodo'] != objetivo) continue;
      final a = actual[campo];
      final b = anterior[campo];
      if (a is! num || b is! num) return 'No disponible';
      // Los resultados pueden ser acumulados: no comparar meses de distinta duración.
      if (campo == 'resultado_millones' && meses != 12) return 'No comparable';
      final diferencia = a - b;
      if (!campo.endsWith('_millones')) {
        return '${diferencia > 0 ? '+' : ''}${diferencia.toStringAsFixed(2).replaceAll('.', ',')} pp';
      }
      return '${diferencia > 0 ? '+' : ''}${formatoFinanciero(campo, diferencia)}';
    }
    return 'No disponible';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Histórico de ${widget.grupo.toLowerCase()}'),
        backgroundColor: const Color(0xFF102A43), foregroundColor: Colors.white,
        actions: [IconButton(onPressed: cargando ? null : cargar,
          icon: const Icon(Icons.refresh), tooltip: 'Actualizar')]),
      body: cargando ? const Center(child: CircularProgressIndicator())
        : error != null ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('No fue posible consultar el histórico'),
          ElevatedButton(onPressed: cargar, child: const Text('Reintentar')),
        ])) : ListView(padding: const EdgeInsets.all(16), children: [
          Text(widget.nombre, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text('Periodos disponibles: ${historico.length} de 24', style: const TextStyle(fontSize: 19)),
          const Text('Los periodos faltantes no equivalen a valores cero. '
            'No se generan alertas con datos preliminares.', style: TextStyle(fontSize: 16)),
          if (historico.isEmpty) const Text('No hay registros disponibles.'),
           if (historico.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
             crossAxisAlignment: CrossAxisAlignment.start, children: [
               Text('Variaciones respecto a ${historico.first['periodo']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
               const Text('pp = puntos porcentuales. Importes en millones de COP. ROA, ROE y resultado: periodicidad pendiente de validar. Comparaciones descriptivas, no alertas.'),
               for (final campo in campos.entries) ...[
                 const SizedBox(height: 12),
                 Text(campo.value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                 for (final meses in [1, 3, 6, 12])
                   Text('$meses meses: ${variacion(campo.key, meses)}', style: const TextStyle(fontSize: 17)),
               ],
             ],
           ))),
          for (final registro in historico)
            Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final campo in campos.entries)
                  Text('${campo.value}: ${formatoFinanciero(campo.key, registro[campo.key])}', style: const TextStyle(fontSize: 20)),
                const SizedBox(height: 10),
                PortfolioMetadata(registro: registro),
              ],
            ))),
        ]),
    );
  }
}

const gruposFinancieros = <String, Map<String, String>>{
  'RENTABILIDAD': {'roa': 'ROA', 'roe': 'ROE', 'resultado_millones': 'Resultado financiero'},
  'PATRIMONIO': {'patrimonio_millones': 'Patrimonio', 'activos_millones': 'Activos', 'pasivos_millones': 'Pasivos'},
  'DEPÓSITOS': {'depositos_ahorro_millones': 'Ahorros', 'cdt_millones': 'CDT', 'depositos_corriente_millones': 'Cuentas corrientes'},
};

String formatoFinanciero(String campo, dynamic valor) {
  if (valor is! num || !valor.isFinite) return 'No disponible';
  if (!campo.endsWith('_millones')) return '${valor.toStringAsFixed(2).replaceAll('.', ',')} %';
  final digitos = valor.abs().toStringAsFixed(0);
  final texto = digitos.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return '${valor < 0 ? '-' : ''}\$$texto millones';
}

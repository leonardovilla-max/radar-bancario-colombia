import 'dart:convert';
import 'package:http/http.dart' as http;

class FinancialIndicatorsService {
  static const String baseUrl =
      'https://raw.githubusercontent.com/'
      'leonardovilla-max/radar-bancario-colombia/'
      'main/datos/indicadores';

  static const String fuente =
      'Superintendencia Financiera de Colombia';

  static const List<String> indicadoresCartera = [
    'cartera_vencida_millones',
    'morosidad',
    'cobertura_morosidad',
    'calidad_cartera_con_castigos',
    'calidad_cartera',
    'calidad_cartera_calificacion',
    'cobertura_cartera_cde',
  ];

  static const List<String> indicadoresRentabilidad = [
    'roa', 'roe', 'resultado_millones',
  ];
  static const List<String> indicadoresPatrimonio = [
    'patrimonio_millones', 'activos_millones', 'pasivos_millones',
  ];
  static const List<String> indicadoresDepositos = [
    'depositos_ahorro_millones', 'cdt_millones', 'depositos_corriente_millones',
  ];

  static String formatoPeriodo(DateTime fecha) {
    return '${fecha.year}-'
        '${fecha.month.toString().padLeft(2, '0')}';
  }

  static double? convertirNumero(dynamic valor) {
    if (valor == null) return null;

    final numero = double.tryParse(valor.toString());

    if (numero == null || !numero.isFinite) {
      return null;
    }

    return numero;
  }

  static Future<Map<String, dynamic>?> consultarPeriodo(
      String periodo,
      ) async {
    if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$')
        .hasMatch(periodo)) {
      throw ArgumentError('Periodo inválido');
    }

    final uri = Uri.parse('$baseUrl/$periodo.json');

    final respuesta = await http
        .get(uri)
        .timeout(const Duration(seconds: 20));

    if (respuesta.statusCode == 404) {
      return null;
    }

    if (respuesta.statusCode != 200) {
      throw Exception(
        'Error consultando indicadores: '
            '${respuesta.statusCode}',
      );
    }

    final datos = jsonDecode(
      utf8.decode(respuesta.bodyBytes),
    );

    if (datos is! Map<String, dynamic>) {
      throw Exception('Formato de datos incorrecto');
    }

    if (datos['periodo_archivo'] != periodo) {
      throw Exception('El periodo no coincide');
    }

    final entidades = datos['entidades'];

    if (entidades is! List ||
        entidades.isEmpty ||
        entidades.length != datos['total_entidades']) {
      throw Exception('Información incompleta');
    }

    return datos;
  }

  static List<Map<String, dynamic>> procesarDatos(
      Map<String, dynamic> datos,
      ) {
    final resultado = <Map<String, dynamic>>[];
    final identificadores = <String>{};

    for (final elemento in datos['entidades'] as List) {
      final entidad = Map<String, dynamic>.from(elemento);

      final identificador =
      entidad['identificador'].toString();

      if (!RegExp(r'^\d+:\d+$')
          .hasMatch(identificador)) {
        throw Exception('Identificador inválido');
      }

      if (!identificadores.add(identificador)) {
        throw Exception('Entidad duplicada');
      }

      final registro = <String, dynamic>{
        ...entidad,
        'fuente': fuente,
        'url_fuente': datos['fuente'],
        'periodo': datos['periodo_archivo'],
        'encabezado_fecha': datos['encabezado_fecha'],
        'fecha_consulta': datos['fecha_consulta'],
        'fecha_corte_confirmada':
        datos['fecha_corte_confirmada'] == true,
        'estado_validacion': datos['estado_validacion'],
        'estado_financiero': 'Sin evaluar',
      };

      for (final indicador in [...indicadoresCartera, ...indicadoresRentabilidad, ...indicadoresPatrimonio, ...indicadoresDepositos]) {
        registro[indicador] =
            convertirNumero(entidad[indicador]);
      }

      registro['datos_completos'] =
          indicadoresCartera.every(
                (indicador) => registro[indicador] != null,
          );

      registro['requiere_revision'] =
          entidad['requiere_revision'] == true ||
              registro['morosidad'] == null ||
              registro['cobertura_morosidad'] == null ||
              registro['morosidad'] == 0 ||
              registro['cobertura_morosidad'] == 0 ||
              registro['fecha_corte_confirmada'] != true;

      registro['estado_datos'] =
      registro['datos_completos'] != true
          ? 'Información incompleta'
          : registro['fecha_corte_confirmada'] != true
          ? 'Información preliminar'
          : 'Información disponible';

      resultado.add(registro);
    }

    return resultado;
  }

  static Future<String> obtenerUltimoPeriodo() async {
    final ahora = DateTime.now();

    for (int i = 0; i < 12; i++) {
      final fecha = DateTime(
        ahora.year,
        ahora.month - i,
        1,
      );

      final periodo = formatoPeriodo(fecha);
      final datos = await consultarPeriodo(periodo);

      if (datos != null) {
        return periodo;
      }
    }

    throw Exception(
      'No hay indicadores financieros disponibles',
    );
  }

  static Future<List<Map<String, dynamic>>>
  obtenerIndicadoresActuales() async {
    final periodo = await obtenerUltimoPeriodo();
    final datos = await consultarPeriodo(periodo);

    if (datos == null) {
      throw Exception('No hay datos disponibles');
    }

    return procesarDatos(datos);
  }

  static Future<List<Map<String, dynamic>>>
  obtenerHistorico({
    required int tipoEntidad,
    required int codigoEntidad,
    int meses = 24,
  }) async {
    if (meses < 1 || meses > 120) {
      throw ArgumentError('Periodo histórico inválido');
    }

    final ultimoPeriodo = await obtenerUltimoPeriodo();

    final ultimaFecha =
    DateTime.parse('$ultimoPeriodo-01');

    final identificador =
        '$tipoEntidad:$codigoEntidad';

    final historico = <Map<String, dynamic>>[];

    for (int i = 0; i < meses; i++) {
      final fecha = DateTime(
        ultimaFecha.year,
        ultimaFecha.month - i,
        1,
      );

      final periodo = formatoPeriodo(fecha);
      final datos = await consultarPeriodo(periodo);

      if (datos == null) continue;

      final entidades = procesarDatos(datos);

      for (final entidad in entidades) {
        if (entidad['identificador'] == identificador) {
          historico.add(entidad);
          break;
        }
      }
    }

    historico.sort(
          (a, b) => b['periodo']
          .toString()
          .compareTo(a['periodo'].toString()),
    );

    return historico;
  }
}
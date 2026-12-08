import 'dart:convert';
import 'package:http/http.dart' as http;

class SolvencyService {
  static const String apiUrl =
      'https://www.datos.gov.co/resource/x586-r5d2.json';

  static const String fuente =
      'Superintendencia Financiera de Colombia';

  static const int renglonBasica = 45;
  static const int renglonTotal = 60;

  static Future<List<Map<String, dynamic>>> consultar(
      Map<String, String> parametros,
      ) async {
    final uri = Uri.parse(apiUrl).replace(
      queryParameters: parametros,
    );

    final respuesta = await http
        .get(uri)
        .timeout(const Duration(seconds: 30));

    if (respuesta.statusCode != 200) {
      throw Exception(
        'Error consultando solvencia: ${respuesta.statusCode}',
      );
    }

    final datos = jsonDecode(
      utf8.decode(respuesta.bodyBytes),
    );

    if (datos is! List) {
      throw Exception('Formato de datos incorrecto');
    }

    return datos
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<String> obtenerUltimaFecha() async {
    final datos = await consultar({
      '\$select': 'max(fecha) as fecha',
      '\$where':
      'uc = 14 AND columna = 5 '
          'AND renglon in (45,60) '
          'AND tipo_entidad in (1,2,4)',
    });

    if (datos.isEmpty || datos.first['fecha'] == null) {
      throw Exception('No hay fechas disponibles');
    }

    return datos.first['fecha'].toString();
  }

  static List<Map<String, dynamic>> procesarDatos(
      List<Map<String, dynamic>> datos,
      ) {
    final entidades = <String, Map<String, dynamic>>{};

    for (final registro in datos) {
      final tipo = registro['tipo_entidad'].toString();
      final codigo = registro['codigo_entidad'].toString();
      final fecha = registro['fecha'].toString();

      final identificador = '$tipo:$codigo';
      final clave = '$identificador:$fecha';

      final renglon = int.tryParse(
        registro['renglon'].toString(),
      );

      final valor = double.tryParse(
        registro['valor'].toString(),
      );

      if (valor == null || !valor.isFinite) {
        continue;
      }

      final entidad = entidades.putIfAbsent(
        clave,
            () => {
          'identificador': identificador,
          'tipo_entidad': tipo,
          'codigo_entidad': codigo,
          'nombre_entidad': registro['nombre_entidad'],
          'fecha': fecha,
          'solvencia_basica': null,
          'solvencia_total': null,
          'fuente': fuente,
          'estado_financiero': 'Sin evaluar',
        },
      );

      if (renglon == renglonBasica) {
        entidad['solvencia_basica'] = valor;
      }

      if (renglon == renglonTotal) {
        entidad['solvencia_total'] = valor;
      }
    }

    final resultado = entidades.values.toList();

    for (final entidad in resultado) {
      final completa =
          entidad['solvencia_basica'] != null &&
              entidad['solvencia_total'] != null;

      final fecha = DateTime.tryParse(
        entidad['fecha'].toString(),
      );

      final antiguedad = fecha == null
          ? null
          : DateTime.now().difference(fecha).inDays;

      entidad['datos_completos'] = completa;
      entidad['antiguedad_dias'] = antiguedad;

      entidad['estado_datos'] = !completa
          ? 'Información incompleta'
          : 'Información disponible';
    }

    resultado.sort(
          (a, b) => b['fecha']
          .toString()
          .compareTo(a['fecha'].toString()),
    );

    return resultado;
  }

  static Future<List<Map<String, dynamic>>>
  obtenerSolvenciaActual() async {
    final fecha = await obtenerUltimaFecha();

    final datos = await consultar({
      '\$where':
      "fecha = '$fecha' "
          'AND uc = 14 '
          'AND columna = 5 '
          'AND renglon in (45,60) '
          'AND tipo_entidad in (1,2,4)',
      '\$limit': '5000',
    });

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

    final ultimaFecha = DateTime.parse(
      await obtenerUltimaFecha(),
    );

    final desde = DateTime(
      ultimaFecha.year,
      ultimaFecha.month - meses + 1,
      1,
    ).toIso8601String();

    final datos = await consultar({
      '\$where':
      'tipo_entidad = $tipoEntidad '
          'AND codigo_entidad = $codigoEntidad '
          "AND fecha >= '$desde' "
          'AND uc = 14 '
          'AND columna = 5 '
          'AND renglon in (45,60)',
      '\$order': 'fecha DESC',
      '\$limit': '5000',
    });

    return procesarDatos(datos);
  }
}
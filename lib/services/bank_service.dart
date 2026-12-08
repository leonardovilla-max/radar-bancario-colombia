
import 'dart:convert';
import 'package:http/http.dart' as http;

class BankService {
  static const String fogafinUrl =
      'https://www.fogafin.gov.co/';

  static const String superfinancieraUrl =
      'https://www.superfinanciera.gov.co/';

  static const String apiUrl =
      'https://www.datos.gov.co/resource/axk9-g2nh.json';

  static const int coberturaFogafin = 50000000;

  static const List<int> cdtPlazos = [
    30, 45, 60, 90, 120, 180,
    270, 360, 540, 720, 1080, 1800
  ];

  static const List<String> indicadores = [
    'Solvencia',
    'Liquidez',
    'Calidad de cartera',
    'Rentabilidad',
    'Patrimonio',
    'Depositos',
    'Calificacion crediticia',
    'Alertas oficiales'
  ];

  static const String estadoInicial =
      'Informacion pendiente de verificacion';

  static Future<List<Map<String, dynamic>>> consultar(
      Map<String, String> parametros,
      ) async {
    final uri = Uri.parse(apiUrl).replace(
      queryParameters: parametros,
    );

    final respuesta = await http.get(uri).timeout(
      const Duration(seconds: 30),
    );

    if (respuesta.statusCode != 200) {
      throw Exception(
        'Error de conexion: ${respuesta.statusCode}',
      );
    }

    final datos = jsonDecode(
      utf8.decode(respuesta.bodyBytes),
    ) as List;

    return datos
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<String> obtenerUltimaFecha() async {
    final datos = await consultar({
      'tipoentidad': '1',
      'uca': '1',
      '\$select': 'max(fechacorte) as fecha',
    });

    if (datos.isEmpty || datos.first['fecha'] == null) {
      throw Exception('No hay fechas disponibles');
    }

    return datos.first['fecha'].toString();
  }

  static Future<List<Map<String, dynamic>>>
  obtenerTasasCDT() async {
    final fecha = await obtenerUltimaFecha();

    return consultar({
      'tipoentidad': '1',
      'uca': '1',
      'fechacorte': fecha,
      '\$where': 'subcuenta not in (900,910)',
      '\$limit': '5000',
      '\$order': 'nombreentidad,subcuenta',
    });
  }
}

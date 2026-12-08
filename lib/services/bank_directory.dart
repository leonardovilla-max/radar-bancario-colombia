
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'bank_service.dart';

class BankDirectory {
  static const String fogafinUrl =
      'https://www.fogafin.gov.co/entidades-inscritas';

  static const List<int> tiposPermitidos = [1, 2, 4];

  static String tipoEntidad(int codigo) {
    switch (codigo) {
      case 1:
        return 'Banco';
      case 2:
        return 'Corporación financiera';
      case 4:
        return 'Compañía de financiamiento';
      default:
        return 'Otra entidad';
    }
  }

  static String normalizar(String nombre) {
    return nombre
        .toLowerCase()
        .replaceAll(RegExp('[áàä]'), 'a')
        .replaceAll(RegExp('[éèë]'), 'e')
        .replaceAll(RegExp('[íìï]'), 'i')
        .replaceAll(RegExp('[óòö]'), 'o')
        .replaceAll(RegExp('[úùü]'), 'u')
        .replaceAll(RegExp('[^a-z0-9]'), '');
  }

  static Future<List<String>> obtenerFogafin() async {
    final respuesta = await http
        .get(Uri.parse(fogafinUrl))
        .timeout(const Duration(seconds: 30));

    if (respuesta.statusCode != 200) {
      throw Exception(
        'No fue posible consultar Fogafín',
      );
    }

    final html = utf8.decode(respuesta.bodyBytes);

    final patron = RegExp(
      r'<p[^>]*coh-ce-cpt_link_item-9217fdfb[^>]*>\s*([^<]+)',
      caseSensitive: false,
    );

    final entidades = patron
        .allMatches(html)
        .map((e) => e.group(1)!.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();

    if (entidades.isEmpty) {
      throw Exception(
        'No se pudo identificar el directorio de Fogafín',
      );
    }

    return entidades;
  }

  static Future<List<Map<String, dynamic>>>
  obtenerEntidadesCDT() async {
    final ultimaFecha =
    await BankService.obtenerUltimaFecha();

    final desde = DateTime.parse(ultimaFecha)
        .subtract(const Duration(days: 90))
        .toIso8601String();

    return BankService.consultar({
      'uca': '1',
      '\$where':
      "tipoentidad in (1,2,4) "
          "AND fechacorte >= '$desde' "
          "AND subcuenta not in (900,910) "
          "AND tasa > 0",
      '\$select':
      'tipoentidad,codigoentidad,nombreentidad,'
          'max(fechacorte) as ultimo_reporte',
      '\$group':
      'tipoentidad,codigoentidad,nombreentidad',
      '\$order': 'tipoentidad,codigoentidad',
      '\$limit': '5000',
    });
  }

  static Future<List<Map<String, dynamic>>>
  obtenerDirectorio() async {
    final fogafin = await obtenerFogafin();
    final entidades = await obtenerEntidadesCDT();

    final nombres = fogafin.map(normalizar).toSet();

    return entidades.map((entidad) {
      final nombre = entidad['nombreentidad'].toString();

      final tipo = int.tryParse(
        entidad['tipoentidad'].toString(),
      ) ??
          0;

      final coincidencia =
      nombres.contains(normalizar(nombre));

      return {
        ...entidad,
        'categoria': tipoEntidad(tipo),
        'coincidencia_fogafin': coincidencia,
        'estado_verificacion': coincidencia
            ? 'Coincidencia encontrada'
            : 'Pendiente de verificación',
        'estado_financiero': 'Sin evaluar',
      };
    }).toList();
  }
}

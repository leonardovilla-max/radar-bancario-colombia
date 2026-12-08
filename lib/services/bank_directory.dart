import 'dart:convert';
import 'package:http/http.dart' as http;
import 'bank_service.dart';

class BankDirectory {
  static const String fogafinUrl =
      'https://www.fogafin.gov.co/entidades-inscritas';

  static const String fogafinJsonUrl =
      'https://raw.githubusercontent.com/leonardovilla-max/'
      'radar-bancario-colombia/main/datos/fogafin.json';

  static const List<int> tiposPermitidos = [1, 2, 4];

  static const Map<String, String> equivalencias = {
    '1:1': 'Banco de Bogotá S.A.',
    '1:2': 'Banco Popular S.A.',
    '1:6': 'Itaú Colombia S.A.',
    '1:7': 'Bancolombia S.A.',
    '1:12': 'Banco GNB Sudameris S.A.',
    '1:13': 'Banco BBVA Colombia S.A.',
    '1:23': 'Banco de Occidente S.A.',
    '1:30': 'Banco Caja Social S.A.',
    '1:39': 'Banco Davivienda S.A.',
    '1:43': 'Banco Agrario de Colombia S.A.',
    '1:49': 'Banco Comercial AV Villas S.A.',
    '1:51': 'Ban100 S.A.',
    '1:52': 'Banco de las Microfinanzas - Bancamía S.A.',
    '1:53': 'Banco W S.A.',
    '1:54': 'Banco Coomeva S. A.',
    '1:55': 'Banco Finandina S.A.',
    '1:56': 'Banco Falabella S.A.',
    '1:57': 'Banco Pichincha S.A.',
    '1:58': 'Banco Cooperativo Coopcentral',
    '1:59': 'Banco Santander Colombia S.A.',
    '1:60': 'Banco Mundo Mujer S.A.',
    '1:62': 'Banco de la Microempresa de Colombia S.A.',
    '1:63': 'Banco Serfinanza S.A.',
    '1:65': 'Lulo Bank S.A.',
    '1:66': 'Banco BTG Pactual Colombia S.A.',
    '1:67': 'Banco Unión S.A.',
    '1:68': 'Banco Contactar S.A.',
    '2:11': 'Corporación Financiera Colombiana S.A.',
    '4:26': 'Compañía de Financiamiento Tuya S.A.',
    '4:31': 'GM Financial Colombia S.A. Compañía de Financiamiento',
    '4:46': 'Coltefinanciera S.A. Compañía de Financiamiento',
    '4:108': 'Iris CF Compañía de Financiamiento S.A.',
    '4:117': 'Credifamilia Compañía de Financiamiento S.A.',
    '4:118': 'Crezcamos S.A Compañía de Financiamiento',
    '4:120': 'La Hipotecaria Compañía de Financiamiento S.A',
    '4:121': 'Financiera Juriscoop S.A. Compañía de Financiamiento',
    '4:122': 'RCI Colombia S.A Compañia de Financiamiento',
    '4:127': 'Bold CF Compañía de Financiamiento S.A.',
    '4:128': 'NU. Colombia Compañía de Financiamiento S.A.',
    '4:129': 'KOA Compañía de Financiamiento S.A.',
    '4:132': 'PLATA S.A. Compañía de Financiamiento',
  };

  static const Map<String, Map<String, String>>
  registrosHistoricos = {
    '1:42': {
      'nombre_anterior': 'Banco Colpatria',
      'nombre_intermedio': 'DAVIbank',
      'nombre_referenciado': 'Lambda Bank S.A.',
      'ultimo_reporte_cdt': '2026-10-30',
      'observacion':
      'Cambio societario. No utilizar tasas históricas '
          'como ofertas vigentes. Verificar identidad jurídica '
          'y situación de los depósitos.',
    },
  };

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
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp('[^a-z0-9]'), '');
  }

  static Future<Map<String, dynamic>>
  obtenerDatosFogafin() async {
    final respuesta = await http
        .get(Uri.parse(fogafinJsonUrl))
        .timeout(const Duration(seconds: 30));

    if (respuesta.statusCode != 200) {
      throw Exception(
        'No fue posible consultar el directorio de Fogafín',
      );
    }

    final datos = jsonDecode(
      utf8.decode(respuesta.bodyBytes),
    );

    if (datos is! Map<String, dynamic>) {
      throw Exception('Formato de datos incorrecto');
    }

    final entidades = datos['entidades'];

    if (entidades is! List ||
        entidades.length < 40 ||
        entidades.length != datos['total_entidades'] ||
        entidades.any(
              (e) => e is! String || e.trim().isEmpty,
        )) {
      throw Exception(
        'El directorio de Fogafín está incompleto',
      );
    }

    if (datos['fuente'] != fogafinUrl) {
      throw Exception('Fuente de datos no reconocida');
    }

    final fecha = DateTime.tryParse(
      datos['fecha_actualizacion'].toString(),
    );

    if (fecha == null) {
      throw Exception('Fecha de actualización inválida');
    }

    final antiguedad =
    DateTime.now().toUtc().difference(fecha.toUtc());

    if (antiguedad.isNegative) {
      throw Exception('Fecha de actualización futura');
    }

    return {
      ...datos,
      'datos_vigentes':
      antiguedad <= const Duration(days: 3),
      'antiguedad_dias': antiguedad.inDays,
    };
  }

  static Future<List<String>> obtenerFogafin() async {
    final datos = await obtenerDatosFogafin();

    return List<String>.from(datos['entidades']);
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
    final datosFogafin = await obtenerDatosFogafin();

    final fogafin =
    List<String>.from(datosFogafin['entidades']);

    final entidades = await obtenerEntidadesCDT();

    final nombresFogafin = {
      for (final nombre in fogafin)
        normalizar(nombre): nombre,
    };

    final vigente =
        datosFogafin['datos_vigentes'] == true;

    final resultado = <Map<String, dynamic>>[];

    for (final entidad in entidades) {
      final nombre =
      entidad['nombreentidad'].toString();

      final tipo = int.tryParse(
        entidad['tipoentidad'].toString(),
      ) ??
          0;

      if (!tiposPermitidos.contains(tipo)) {
        continue;
      }

      final codigo =
      entidad['codigoentidad'].toString();

      final identificador = '$tipo:$codigo';

      final historico =
      registrosHistoricos[identificador];

      if (historico != null) {
        final fechaReporte = DateTime.tryParse(
          entidad['ultimo_reporte'].toString(),
        );

        final fechaLimite = DateTime.parse(
          historico['ultimo_reporte_cdt']!,
        );

        if (fechaReporte != null &&
            !fechaReporte.isAfter(fechaLimite)) {
          continue;
        }
      }

      final equivalencia =
      equivalencias[identificador];

      String? nombreFogafin;

      String metodo = 'Sin coincidencia';

      if (historico == null) {
        nombreFogafin =
        nombresFogafin[normalizar(nombre)];

        if (nombreFogafin != null) {
          metodo = 'Nombre exacto normalizado';
        } else if (equivalencia != null) {
          nombreFogafin =
          nombresFogafin[normalizar(equivalencia)];

          if (nombreFogafin != null) {
            metodo = 'Equivalencia por código';
          }
        }
      }

      final coincidencia = nombreFogafin != null;

      String estado;

      if (!vigente) {
        estado = 'Información desactualizada';
      } else if (historico != null) {
        estado = 'Nuevo reporte de entidad histórica. '
            'Requiere revisión';
      } else if (coincidencia) {
        estado = metodo == 'Equivalencia por código'
            ? 'Coincidencia por equivalencia'
            : 'Coincidencia encontrada';
      } else {
        estado = 'Pendiente de verificación';
      }

      resultado.add({
        ...entidad,
        'identificador': identificador,
        'nombre_superfinanciera': nombre,
        'nombreentidad': nombreFogafin ?? nombre,
        'nombre_fogafin': nombreFogafin,
        'categoria': tipoEntidad(tipo),
        'coincidencia_fogafin': coincidencia,
        'metodo_coincidencia': metodo,
        'revision_especial': historico != null,
        'observacion': historico != null
            ? historico['observacion']
            : identificador == '1:51'
            ? 'Anteriormente Banco Credifinanciera'
            : '',
        'fecha_fogafin':
        datosFogafin['fecha_actualizacion'],
        'fuente_fogafin': fogafinUrl,
        'datos_fogafin_vigentes': vigente,
        'estado_verificacion': estado,
        'estado_financiero': 'Sin evaluar',
        'oferta_cdt_vigente_confirmada': false,
      });
    }

    resultado.sort(
          (a, b) => normalizar(
        a['nombreentidad'].toString(),
      ).compareTo(
        normalizar(b['nombreentidad'].toString()),
      ),
    );

    return resultado;
  }

  static List<Map<String, String>>
  obtenerRegistrosHistoricos() {
    return registrosHistoricos.entries.map((registro) {
      return {
        'identificador': registro.key,
        ...registro.value,
      };
    }).toList();
  }
}
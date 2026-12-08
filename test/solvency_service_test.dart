import 'package:flutter_test/flutter_test.dart';
import '../lib/services/solvency_service.dart';
import '../lib/services/bank_directory.dart';

void main() {
  test('Consultar solvencia oficial e historica', () async {
    final fecha = await SolvencyService.obtenerUltimaFecha();

    print('\nULTIMA FECHA DISPONIBLE: $fecha');

    final datos =
    await SolvencyService.obtenerSolvenciaActual();

    expect(datos, isNotEmpty);

    final codigos = BankDirectory.equivalencias.keys.toSet();

    final encontradas = datos.where(
          (e) => codigos.contains(e['identificador']),
    ).toList();

    final completas = encontradas.where(
          (e) => e['datos_completos'] == true,
    ).toList();

    final faltantes = codigos.difference(
      encontradas
          .map((e) => e['identificador'].toString())
          .toSet(),
    );

    print('\nRESUMEN DE COBERTURA');
    print('Entidades esperadas: ${codigos.length}');
    print('Entidades encontradas: ${encontradas.length}');
    print('Entidades con datos completos: ${completas.length}');
    print('Entidades faltantes: $faltantes');

    for (final entidad in encontradas) {
      print(
        '${entidad['identificador']} | '
            '${entidad['nombre_entidad']} | '
            'Basica: ${entidad['solvencia_basica']} % | '
            'Total: ${entidad['solvencia_total']} %',
      );
    }

    expect(encontradas.length, codigos.length);
    expect(completas.length, codigos.length);

    final historico = await SolvencyService.obtenerHistorico(
      tipoEntidad: 1,
      codigoEntidad: 1,
      meses: 24,
    );

    expect(historico, isNotEmpty);

    print('\nHISTORICO BANCO DE BOGOTA');

    for (final registro in historico) {
      print(
        '${registro['fecha']} | '
            'Basica: ${registro['solvencia_basica']} % | '
            'Total: ${registro['solvencia_total']} %',
      );
    }

    print('\nTotal periodos historicos: ${historico.length}');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
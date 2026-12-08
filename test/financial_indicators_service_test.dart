import 'package:flutter_test/flutter_test.dart';
import '../lib/services/financial_indicators_service.dart';
import '../lib/services/bank_directory.dart';

void main() {
  test(
    'Verificar indicadores financieros reales',
        () async {
      final periodo =
      await FinancialIndicatorsService.obtenerUltimoPeriodo();

      print('Último periodo: $periodo');

      final datos =
      await FinancialIndicatorsService.obtenerIndicadoresActuales();

      final esperadas =
      BankDirectory.equivalencias.keys.toSet();

      final encontradas = datos
          .map((e) => e['identificador'].toString())
          .toSet();

      final faltantes = esperadas.difference(encontradas);

      print('Total entidades: ${datos.length}');
      print('Entidades esperadas: ${esperadas.length}');
      print('Entidades faltantes: $faltantes');

      expect(faltantes, isEmpty);

      final banco = datos.firstWhere(
            (e) => e['identificador'] == '1:1',
      );

      print('Banco: ${banco['nombre_entidad']}');
      print('Morosidad: ${banco['morosidad']} %');
      print('Cobertura: ${banco['cobertura_morosidad']} %');
      print('Validación: ${banco['estado_validacion']}');

      expect(banco['morosidad'], isNotNull);
      expect(banco['cobertura_morosidad'], isNotNull);

      final historico =
      await FinancialIndicatorsService.obtenerHistorico(
        tipoEntidad: 1,
        codigoEntidad: 1,
        meses: 3,
      );

      print('Periodos históricos: ${historico.length}');

      expect(historico, isNotEmpty);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
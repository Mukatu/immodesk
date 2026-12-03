import 'package:flutter_test/flutter_test.dart';
import 'package:immodesk_mobile/features/meters/presentation/controllers/meter_reading_controller.dart';

void main() {
  // Schéma zod de `meter-reading-operation.handler.ts` : `photoDocumentId`
  // et `notes` sont `.optional()` (clé absente OK, `null` refusé).
  test('le payload METER_READING ne contient aucune valeur null', () {
    final Map<String, dynamic> payload = buildMeterReadingPayload(
      meterId: '0b0f6f0e-0000-4000-8000-000000000001',
      readingDate: '2026-12-03',
      currentIndex: 1258,
      rolloverApplied: false,
      clientRef: '01J0000000000000000000000A',
    );
    expect(payload.values.where((v) => v == null), isEmpty);
    expect(payload['meterId'], isNotNull);
    expect(payload['currentIndex'], 1258);
  });
}

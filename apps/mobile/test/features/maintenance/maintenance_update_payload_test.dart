import 'package:flutter_test/flutter_test.dart';
import 'package:immodesk_mobile/features/maintenance/presentation/controllers/maintenance_update_controller.dart';

void main() {
  // Schéma zod de `maintenance-update-operation.handler.ts` : `message` et
  // `photoDocumentId` sont `.optional()` (clé absente OK, `null` refusé).
  test('sans message, aucune clé null n\'est envoyée', () {
    final Map<String, dynamic> payload = buildMaintenanceUpdatePayload(
      requestId: '0b0f6f0e-0000-4000-8000-000000000002',
      newStatus: 'IN_PROGRESS',
      message: '   ',
      clientRef: '01J0000000000000000000000B',
    );
    expect(payload.values.where((v) => v == null), isEmpty);
    expect(payload.containsKey('message'), isFalse);
    expect(payload['newStatus'], 'IN_PROGRESS');
  });

  test('le message est rogné', () {
    final Map<String, dynamic> payload = buildMaintenanceUpdatePayload(
      requestId: 'r',
      message: ' fuite réparée ',
      clientRef: 'c',
    );
    expect(payload['message'], 'fuite réparée');
  });
}

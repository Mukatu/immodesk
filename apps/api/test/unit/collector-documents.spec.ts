import {
  assertDocumentsAttachable,
  assertRelatedEntityInCollectorScope,
} from '../../src/modules/documents/application/collector-document-scope';
import { DocumentsService } from '../../src/modules/documents/application/documents.service';
import {
  assertCollectorMayUpload,
  isAttachableByCollector,
  isCollectorRestricted,
} from '../../src/modules/documents/domain/collector-document-policy';
import { DomainError } from '../../src/shared/errors/domain-error';

function codeOf(fn: () => unknown): string | null {
  try {
    fn();
    return null;
  } catch (error) {
    return error instanceof DomainError ? error.code : 'OTHER';
  }
}

describe('Politique de téléversement du démarcheur', () => {
  it('ne restreint que le rôle COLLECTOR', () => {
    expect(isCollectorRestricted('COLLECTOR')).toBe(true);
    for (const role of ['OWNER', 'MANAGER', 'ACCOUNTANT', 'VIEWER', null] as const) {
      expect(isCollectorRestricted(role)).toBe(false);
    }
  });

  it.each([
    ['INSPECTION_PHOTO', 'image/jpeg'],
    ['SIGNATURE', 'image/png'],
    ['MAINTENANCE_PHOTO', 'image/webp'],
    ['TRANSFER_PROOF', 'application/pdf'],
    ['OTHER', 'image/jpeg'],
  ] as const)('accepte %s en %s', (kind, mimeType) => {
    expect(codeOf(() => assertCollectorMayUpload({ kind, mimeType }))).toBeNull();
  });

  it.each([
    'ID_DOCUMENT',
    'LEASE_CONTRACT',
    'MANDATE',
    'BANK_STATEMENT',
    'RECEIPT_PDF',
    'OWNER_STATEMENT_PDF',
    'EXPENSE_INVOICE',
    'INSPECTION_REPORT',
    'PROPERTY_PHOTO',
  ] as const)('refuse le type sensible %s (403)', (kind) => {
    expect(codeOf(() => assertCollectorMayUpload({ kind, mimeType: 'image/jpeg' }))).toBe(
      'DOCUMENTS.FORBIDDEN_FOR_ROLE',
    );
  });

  it('refuse un PDF pour une photo et un CSV pour une preuve', () => {
    expect(
      codeOf(() => assertCollectorMayUpload({ kind: 'SIGNATURE', mimeType: 'application/pdf' })),
    ).toBe('DOCUMENTS.FORBIDDEN_FOR_ROLE');
    expect(codeOf(() => assertCollectorMayUpload({ kind: 'OTHER', mimeType: 'text/csv' }))).toBe(
      'DOCUMENTS.FORBIDDEN_FOR_ROLE',
    );
  });

  it('refuse un rattachement à un tiers, au patrimoine ou à la banque', () => {
    for (const relatedEntityType of ['tenant', 'landlord', 'property', 'bank_statement'] as const) {
      expect(
        codeOf(() =>
          assertCollectorMayUpload({ kind: 'OTHER', mimeType: 'image/jpeg', relatedEntityType }),
        ),
      ).toBe('DOCUMENTS.FORBIDDEN_FOR_ROLE');
    }
  });

  it('ne rattache que ses propres pièces de terrain', () => {
    expect(isAttachableByCollector({ kind: 'SIGNATURE', uploaded_by_user_id: 'u1' }, 'u1')).toBe(
      true,
    );
    expect(isAttachableByCollector({ kind: 'SIGNATURE', uploaded_by_user_id: 'u2' }, 'u1')).toBe(
      false,
    );
    expect(isAttachableByCollector({ kind: 'SIGNATURE', uploaded_by_user_id: null }, 'u1')).toBe(
      false,
    );
    expect(isAttachableByCollector({ kind: 'ID_DOCUMENT', uploaded_by_user_id: 'u1' }, 'u1')).toBe(
      false,
    );
  });
});

/** Faux client transactionnel : seules les lectures utilisées sont simulées. */
function fakeTx(overrides: Record<string, unknown> = {}) {
  const none = { findFirst: jest.fn().mockResolvedValue(null) };
  return {
    organization_members: { findFirst: jest.fn().mockResolvedValue({ role: 'COLLECTOR' }) },
    documents: { findMany: jest.fn().mockResolvedValue([]) },
    leases: none,
    inspections: none,
    inspection_items: none,
    meter_readings: none,
    maintenance_requests: none,
    maintenance_updates: none,
    ...overrides,
  } as never;
}

describe('Contrôle de rattachement (assertDocumentsAttachable)', () => {
  it('laisse passer un gestionnaire sans lire les documents', async () => {
    const tx = fakeTx({
      organization_members: { findFirst: jest.fn().mockResolvedValue({ role: 'MANAGER' }) },
    });
    await expect(assertDocumentsAttachable(tx, 'org', 'u1', ['d1'])).resolves.toBeUndefined();
  });

  it('refuse au démarcheur la pièce d’un autre ou un type sensible', async () => {
    const rows = [
      { id: 'd1', kind: 'INSPECTION_PHOTO', uploaded_by_user_id: 'u2' },
      { id: 'd2', kind: 'ID_DOCUMENT', uploaded_by_user_id: 'u1' },
    ];
    const tx = fakeTx({ documents: { findMany: jest.fn().mockResolvedValue(rows) } });
    await expect(assertDocumentsAttachable(tx, 'org', 'u1', ['d1'])).rejects.toMatchObject({
      code: 'DOCUMENTS.ATTACHMENT_FORBIDDEN',
    });
    await expect(assertDocumentsAttachable(tx, 'org', 'u1', ['d2'])).rejects.toMatchObject({
      code: 'DOCUMENTS.ATTACHMENT_FORBIDDEN',
    });
    await expect(assertDocumentsAttachable(tx, 'org', 'u1', ['absent'])).rejects.toMatchObject({
      code: 'DOCUMENTS.NOT_FOUND',
    });
  });

  it('accepte sa propre signature et ignore les identifiants absents', async () => {
    const rows = [{ id: 'd1', kind: 'SIGNATURE', uploaded_by_user_id: 'u1' }];
    const tx = fakeTx({ documents: { findMany: jest.fn().mockResolvedValue(rows) } });
    await expect(
      assertDocumentsAttachable(tx, 'org', 'u1', ['d1', null, undefined]),
    ).resolves.toBeUndefined();
  });
});

describe('Périmètre du démarcheur (assertRelatedEntityInCollectorScope)', () => {
  it('refuse un bail qui ne lui est pas assigné', async () => {
    await expect(
      assertRelatedEntityInCollectorScope(fakeTx(), 'u1', 'lease', 'l1'),
    ).rejects.toMatchObject({ code: 'DOCUMENTS.FORBIDDEN_FOR_ROLE' });
  });

  it('accepte un état des lieux pas encore synchronisé (outbox)', async () => {
    await expect(
      assertRelatedEntityInCollectorScope(fakeTx(), 'u1', 'inspection', 'i1'),
    ).resolves.toBeUndefined();
  });

  it('refuse l’état des lieux d’un autre sur un lot hors périmètre', async () => {
    const tx = fakeTx({
      inspections: {
        findFirst: jest.fn().mockResolvedValue({ performed_by_user_id: 'u2', unit_id: 'unit-1' }),
      },
    });
    await expect(
      assertRelatedEntityInCollectorScope(tx, 'u1', 'inspection', 'i1'),
    ).rejects.toMatchObject({ code: 'DOCUMENTS.FORBIDDEN_FOR_ROLE' });
  });
});

describe('DocumentsService.createUploadUrl — rôle COLLECTOR', () => {
  it('refuse une pièce d’identité AVANT de signer quoi que ce soit', async () => {
    const storage = { createUploadUrl: jest.fn() };
    const service = new DocumentsService(
      { withTenant: jest.fn() } as never,
      {} as never,
      { get: () => 600 } as never,
      storage as never,
    );
    await expect(
      service.createUploadUrl(
        'org',
        'u1',
        { fileName: 'cni.jpg', mimeType: 'image/jpeg', sizeBytes: 1000, kind: 'ID_DOCUMENT' },
        'COLLECTOR',
      ),
    ).rejects.toMatchObject({ code: 'DOCUMENTS.FORBIDDEN_FOR_ROLE' });
    expect(storage.createUploadUrl).not.toHaveBeenCalled();
  });
});

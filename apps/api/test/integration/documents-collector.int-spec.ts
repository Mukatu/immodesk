import { newId as uuidv7 } from '../../src/shared/ids/uuid';
import { api, startTestApp, stopTestApp, type TestContext } from './helpers';
import {
  addMember,
  createAgency,
  dropOrganization,
  isoDate,
  seedLeases,
  type Agency,
  type BulkPortfolio,
} from './phase3-fixtures';

/** PNG 1x1 valide : un vrai aller-retour vers le stockage (Garage). */
const PNG_1X1 = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  'base64',
);

type Member = { accessToken: string; userId: string };

describe('Documents — téléversement de terrain par le démarcheur (COLLECTOR)', () => {
  let ctx: TestContext;
  let agency: Agency;
  let other: Agency;
  let collector: Member;
  let accountant: Member;
  let viewer: Member;
  let manager: Member;
  let assigned: BulkPortfolio;
  let notAssigned: BulkPortfolio;

  const as = (m: Member, organizationId = agency.organizationId) => ({
    accessToken: m.accessToken,
    organizationId,
  });

  beforeAll(async () => {
    ctx = await startTestApp();
    agency = await createAgency(ctx, 'Pièces terrain');
    other = await createAgency(ctx, 'Pièces terrain B');
    collector = await addMember(ctx, agency.organizationId, 'COLLECTOR');
    accountant = await addMember(ctx, agency.organizationId, 'ACCOUNTANT');
    viewer = await addMember(ctx, agency.organizationId, 'VIEWER');
    manager = await addMember(ctx, agency.organizationId, 'MANAGER');
    assigned = await seedLeases(ctx.admin, agency.organizationId, 1, {
      startDate: isoDate(-60),
      collectorUserId: collector.userId,
      phoneSuffix: '7',
    });
    notAssigned = await seedLeases(ctx.admin, agency.organizationId, 1, {
      startDate: isoDate(-60),
      phoneSuffix: '8',
    });
  }, 90_000);

  afterAll(async () => {
    await dropOrganization(ctx.admin, agency.organizationId, [
      agency.owner.userId,
      collector.userId,
      accountant.userId,
      viewer.userId,
      manager.userId,
    ]);
    await dropOrganization(ctx.admin, other.organizationId, [other.owner.userId]);
    await stopTestApp(ctx);
  });

  /** upload-url → PUT signé → enregistrement, comme l'application mobile. */
  async function upload(
    member: Member,
    body: { kind: string; relatedEntityType?: string; relatedEntityId?: string },
  ) {
    const signed = await api(ctx, 'POST', '/documents/upload-url', {
      ...as(member),
      body: { fileName: 'photo.png', mimeType: 'image/png', sizeBytes: PNG_1X1.length, ...body },
    });
    if (signed.status !== 201) return { signed, registered: null };
    const put = await fetch(signed.body.uploadUrl, {
      method: 'PUT',
      headers: { 'Content-Type': 'image/png' },
      body: PNG_1X1,
    });
    expect(put.status).toBe(200);
    const registered = await api(ctx, 'POST', '/documents', {
      ...as(member),
      body: {
        objectKey: signed.body.objectKey,
        fileName: 'photo.png',
        mimeType: 'image/png',
        sizeBytes: PNG_1X1.length,
        ...body,
      },
    });
    return { signed, registered };
  }

  it('téléverse une photo d’état des lieux et une signature, puis relit sa photo', async () => {
    const photo = await upload(collector, { kind: 'INSPECTION_PHOTO' });
    expect(photo.signed.status).toBe(201);
    expect(photo.registered?.status).toBe(201);
    expect(photo.registered?.body.uploadedByUserId).toBe(collector.userId);

    const signature = await upload(collector, { kind: 'SIGNATURE' });
    expect(signature.registered?.status).toBe(201);

    // Le mobile relit ses photos : download-url reste ouvert au démarcheur.
    const download = await api(
      ctx,
      'GET',
      `/documents/${photo.registered?.body.id}/download-url`,
      as(collector),
    );
    expect(download.status).toBe(200);

    // Isolation inter-organisations : invisible (404) pour une autre agence.
    const foreign = await api(ctx, 'GET', `/documents/${photo.registered?.body.id}/download-url`, {
      accessToken: other.owner.accessToken,
      organizationId: other.organizationId,
    });
    expect(foreign.status).toBe(404);
  });

  it('refuse un type sensible (403), à la demande d’URL comme à l’enregistrement', async () => {
    for (const kind of ['ID_DOCUMENT', 'LEASE_CONTRACT', 'MANDATE', 'BANK_STATEMENT']) {
      const res = await api(ctx, 'POST', '/documents/upload-url', {
        ...as(collector),
        body: { fileName: 'x.png', mimeType: 'image/png', sizeBytes: 100, kind },
      });
      expect(res.status).toBe(403);
      expect(res.body.code).toBe('DOCUMENTS.FORBIDDEN_FOR_ROLE');
    }

    // Objet légitimement envoyé comme photo, puis déclaré pièce d'identité.
    const signed = await api(ctx, 'POST', '/documents/upload-url', {
      ...as(collector),
      body: { fileName: 'p.png', mimeType: 'image/png', sizeBytes: 100, kind: 'OTHER' },
    });
    expect(signed.status).toBe(201);
    const relabelled = await api(ctx, 'POST', '/documents', {
      ...as(collector),
      body: {
        objectKey: signed.body.objectKey,
        fileName: 'cni.png',
        mimeType: 'image/png',
        sizeBytes: 100,
        kind: 'ID_DOCUMENT',
      },
    });
    expect(relabelled.status).toBe(403);
    expect(relabelled.body.code).toBe('DOCUMENTS.FORBIDDEN_FOR_ROLE');
  });

  it('ne rattache qu’à un bail de sa tournée, jamais à un tiers', async () => {
    const own = await upload(collector, {
      kind: 'TRANSFER_PROOF',
      relatedEntityType: 'lease',
      relatedEntityId: assigned.leases[0].leaseId,
    });
    expect(own.registered?.status).toBe(201);

    const outOfScope = await upload(collector, {
      kind: 'TRANSFER_PROOF',
      relatedEntityType: 'lease',
      relatedEntityId: notAssigned.leases[0].leaseId,
    });
    expect(outOfScope.signed.status).toBe(403);
    expect(outOfScope.signed.body.code).toBe('DOCUMENTS.FORBIDDEN_FOR_ROLE');

    const party = await upload(collector, {
      kind: 'OTHER',
      relatedEntityType: 'tenant',
      relatedEntityId: assigned.leases[0].tenantId,
    });
    expect(party.signed.status).toBe(403);

    // Objet de terrain pas encore synchronisé (outbox) : accepté.
    const pending = await upload(collector, {
      kind: 'INSPECTION_PHOTO',
      relatedEntityType: 'inspection',
      relatedEntityId: uuidv7(),
    });
    expect(pending.registered?.status).toBe(201);
  });

  it('laisse ACCOUNTANT et VIEWER à 403, MANAGER sans restriction', async () => {
    for (const member of [accountant, viewer]) {
      const res = await api(ctx, 'POST', '/documents/upload-url', {
        ...as(member),
        body: { fileName: 'x.png', mimeType: 'image/png', sizeBytes: 100, kind: 'OTHER' },
      });
      expect(res.status).toBe(403);
      expect(res.body.code).toBe('IAM.FORBIDDEN');
    }
    const cni = await upload(manager, {
      kind: 'ID_DOCUMENT',
      relatedEntityType: 'tenant',
      relatedEntityId: notAssigned.leases[0].tenantId,
    });
    expect(cni.registered?.status).toBe(201);
  });

  it('cloisonne les organisations : ni en-tête étranger, ni clé d’un autre tenant', async () => {
    const otherOrg = await api(ctx, 'POST', '/documents/upload-url', {
      ...as(collector, other.organizationId),
      body: { fileName: 'x.png', mimeType: 'image/png', sizeBytes: 100, kind: 'OTHER' },
    });
    // Non-membre : l'organisation est introuvable (404), jamais révélée.
    expect(otherOrg.status).toBe(404);

    const foreignKey = await api(ctx, 'POST', '/documents', {
      ...as(collector),
      body: {
        objectKey: `org/${other.organizationId}/other/${uuidv7()}.png`,
        fileName: 'x.png',
        mimeType: 'image/png',
        sizeBytes: 100,
        kind: 'OTHER',
      },
    });
    expect(foreignKey.status).toBe(422);
    expect(foreignKey.body.code).toBe('DOCUMENTS.OBJECT_KEY_INVALID');
  });

  it('applique la même politique à l’opération DOCUMENT d’un lot de synchronisation', async () => {
    const signed = await api(ctx, 'POST', '/documents/upload-url', {
      ...as(collector),
      body: { fileName: 'p.png', mimeType: 'image/png', sizeBytes: PNG_1X1.length, kind: 'OTHER' },
    });
    expect(signed.status).toBe(201);
    await fetch(signed.body.uploadUrl, {
      method: 'PUT',
      headers: { 'Content-Type': 'image/png' },
      body: PNG_1X1,
    });
    const res = await api(ctx, 'POST', '/sync/batches', {
      ...as(collector),
      body: {
        batchRef: uuidv7(),
        deviceId: 'device-documents',
        devicePlatform: 'android',
        appVersion: '1.4.0',
        operations: [
          {
            clientRef: uuidv7(),
            type: 'DOCUMENT',
            clientCreatedAt: new Date().toISOString(),
            payload: {
              objectKey: signed.body.objectKey,
              fileName: 'cni.png',
              mimeType: 'image/png',
              sizeBytes: PNG_1X1.length,
              kind: 'ID_DOCUMENT',
            },
          },
        ],
      },
    });
    expect(res.status).toBe(200);
    expect(res.body.results[0].outcome).toBe('REJECTED');
    expect(res.body.results[0].code).toBe('DOCUMENTS.FORBIDDEN_FOR_ROLE');
  });
});

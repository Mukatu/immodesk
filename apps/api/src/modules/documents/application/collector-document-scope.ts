import { DomainError } from '../../../shared/errors/domain-error';
import type { TenantClient } from '../../../shared/prisma/prisma.service';
import type { MemberRole } from '../../../shared/tenant/tenant-context';
import {
  isAttachableByCollector,
  isCollectorRestricted,
} from '../domain/collector-document-policy';
import type { RelatedEntityType } from '../domain/document-rules';

/**
 * Périmètre du démarcheur pour les pièces jointes.
 *
 * Un lot est dans son périmètre lorsqu'un bail non supprimé de ce lot lui est
 * assigné (`leases.collector_user_id`), règle déjà appliquée par la
 * synchronisation descendante. Les objets de terrain (état des lieux,
 * relevé, demande ou mise à jour de maintenance) sont dans son périmètre
 * s'il en est l'auteur ou l'assigné, ou si leur lot l'est.
 *
 * Un objet de terrain INEXISTANT est accepté : l'outbox mobile téléverse la
 * photo avant de créer l'état des lieux qui la référencera. Le contrôle qui
 * compte se fait alors au rattachement (`assertDocumentsAttachable`).
 */
export async function assertRelatedEntityInCollectorScope(
  tx: TenantClient,
  userId: string,
  relatedEntityType: RelatedEntityType | null | undefined,
  relatedEntityId: string | null | undefined,
): Promise<void> {
  if (!relatedEntityType || !relatedEntityId) return;
  const inScope = await isInScope(tx, userId, relatedEntityType, relatedEntityId);
  if (!inScope) {
    throw new DomainError('DOCUMENTS.FORBIDDEN_FOR_ROLE', {
      reason: 'RELATED_ENTITY_OUT_OF_SCOPE',
      relatedEntityType,
      relatedEntityId,
    });
  }
}

async function unitInScope(tx: TenantClient, userId: string, unitId: string | null) {
  if (!unitId) return false;
  const lease = await tx.leases.findFirst({
    where: { unit_id: unitId, collector_user_id: userId, deleted_at: null },
    select: { id: true },
  });
  return lease !== null;
}

async function isInScope(
  tx: TenantClient,
  userId: string,
  type: RelatedEntityType,
  id: string,
): Promise<boolean> {
  switch (type) {
    case 'lease': {
      const lease = await tx.leases.findFirst({
        where: { id, collector_user_id: userId, deleted_at: null },
        select: { id: true },
      });
      return lease !== null;
    }
    case 'unit':
      return unitInScope(tx, userId, id);
    case 'inspection':
      return inspectionInScope(tx, userId, id);
    case 'inspection_item': {
      const item = await tx.inspection_items.findFirst({
        where: { id },
        select: { inspection_id: true },
      });
      return item === null || inspectionInScope(tx, userId, item.inspection_id);
    }
    case 'meter_reading': {
      const reading = await tx.meter_readings.findFirst({
        where: { id },
        select: { recorded_by_user_id: true },
      });
      return reading === null || reading.recorded_by_user_id === userId;
    }
    case 'maintenance_request':
      return maintenanceRequestInScope(tx, userId, id);
    case 'maintenance_update': {
      const update = await tx.maintenance_updates.findFirst({
        where: { id },
        select: { author_user_id: true, request_id: true },
      });
      if (update === null || update.author_user_id === userId) return true;
      return maintenanceRequestInScope(tx, userId, update.request_id);
    }
    default:
      return false;
  }
}

async function inspectionInScope(tx: TenantClient, userId: string, id: string) {
  const inspection = await tx.inspections.findFirst({
    where: { id },
    select: { performed_by_user_id: true, unit_id: true },
  });
  if (inspection === null || inspection.performed_by_user_id === userId) return true;
  return unitInScope(tx, userId, inspection.unit_id);
}

async function maintenanceRequestInScope(tx: TenantClient, userId: string, id: string) {
  const request = await tx.maintenance_requests.findFirst({
    where: { id },
    select: { reported_by_user_id: true, assigned_to_user_id: true, unit_id: true },
  });
  if (request === null) return true;
  if (request.reported_by_user_id === userId || request.assigned_to_user_id === userId) return true;
  return unitInScope(tx, userId, request.unit_id);
}

/** Rôle actif de l'utilisateur dans l'organisation de `tx`, ou `null`. */
export async function activeMemberRole(
  tx: TenantClient,
  organizationId: string,
  userId: string,
): Promise<MemberRole | null> {
  const member = await tx.organization_members.findFirst({
    where: { organization_id: organizationId, user_id: userId, status: 'ACTIVE' },
    select: { role: true },
  });
  return (member?.role as MemberRole | undefined) ?? null;
}

/**
 * Contrôle de RATTACHEMENT d'une ou plusieurs pièces à un objet métier
 * (photo d'état des lieux, signature, photo de relevé ou de maintenance,
 * reçu papier, preuve de paiement déclaré).
 *
 * Gestionnaires et propriétaires : inchangé. Démarcheur : chaque pièce doit
 * exister dans l'organisation, avoir été téléversée par lui et relever d'un
 * type de terrain — sinon 403 `DOCUMENTS.ATTACHMENT_FORBIDDEN`. Le rôle est
 * relu en base plutôt que transmis : la règle vaut ainsi pour la route en
 * ligne comme pour le rejeu d'un lot de synchronisation, sans qu'un appelant
 * puisse l'oublier.
 */
export async function assertDocumentsAttachable(
  tx: TenantClient,
  organizationId: string,
  userId: string | null,
  documentIds: ReadonlyArray<string | null | undefined>,
): Promise<void> {
  const ids = [...new Set(documentIds.filter((id): id is string => Boolean(id)))];
  if (ids.length === 0 || !userId) return;
  const role = await activeMemberRole(tx, organizationId, userId);
  if (!isCollectorRestricted(role)) return;

  const rows = await tx.documents.findMany({
    where: { id: { in: ids }, deleted_at: null },
    select: { id: true, kind: true, uploaded_by_user_id: true },
  });
  for (const id of ids) {
    const row = rows.find((r) => r.id === id);
    if (!row) throw new DomainError('DOCUMENTS.NOT_FOUND', { documentId: id });
    if (!isAttachableByCollector(row, userId)) {
      throw new DomainError('DOCUMENTS.ATTACHMENT_FORBIDDEN', { documentId: id });
    }
  }
}

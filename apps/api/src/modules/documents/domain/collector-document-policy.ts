import { DomainError } from '../../../shared/errors/domain-error';
import type { MemberRole } from '../../../shared/tenant/tenant-context';
import type { DocumentKind, RelatedEntityType } from './document-rules';

/**
 * Pièces qu'un démarcheur (`COLLECTOR`) peut téléverser, et sous quels types MIME.
 *
 * Le démarcheur ne produit que des pièces de TERRAIN : photos et signatures
 * d'état des lieux, photo de maintenance, photo de compteur ou de reçu papier
 * (rangées sous `OTHER` par l'application mobile), preuve de virement ou de
 * Mobile Money qu'il déclare. Tout le reste — pièce d'identité, bail, mandat,
 * relevé bancaire, quittance, facture, relevé de gérance — reste réservé au
 * gestionnaire : un démarcheur n'a aucune raison d'en déposer, et un dépôt
 * frauduleux sous ces types serait pris pour une pièce officielle.
 *
 * Photos et signatures : images seulement. Preuves (`TRANSFER_PROOF`,
 * `OTHER`) : images ou PDF, l'avis de virement d'une banque étant souvent un
 * PDF. Jamais de CSV ni de texte brut, qui ne servent qu'aux relevés bancaires.
 */
const IMAGE_MIME_TYPES = ['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/heif'];
const PROOF_MIME_TYPES = [...IMAGE_MIME_TYPES, 'application/pdf'];

export const COLLECTOR_UPLOAD_POLICY: Readonly<Partial<Record<DocumentKind, readonly string[]>>> = {
  INSPECTION_PHOTO: IMAGE_MIME_TYPES,
  SIGNATURE: IMAGE_MIME_TYPES,
  MAINTENANCE_PHOTO: IMAGE_MIME_TYPES,
  TRANSFER_PROOF: PROOF_MIME_TYPES,
  OTHER: PROOF_MIME_TYPES,
};

/** Types de pièce qu'un démarcheur peut téléverser puis rattacher. */
export const COLLECTOR_DOCUMENT_KINDS = Object.keys(COLLECTOR_UPLOAD_POLICY) as DocumentKind[];

/**
 * Entités auxquelles un démarcheur peut rattacher une pièce à l'envoi. Les
 * tiers (bailleur, locataire, garant), le patrimoine, l'organisation, la
 * banque et la gérance n'en font pas partie.
 */
export const COLLECTOR_RELATED_ENTITY_TYPES: readonly RelatedEntityType[] = [
  'lease',
  'unit',
  'inspection',
  'inspection_item',
  'meter_reading',
  'maintenance_request',
  'maintenance_update',
];

/** Vrai si le rôle est soumis à la politique restreinte du démarcheur. */
export function isCollectorRestricted(role: MemberRole | null): boolean {
  return role === 'COLLECTOR';
}

/**
 * Refuse, pour un démarcheur, tout type de pièce, type MIME ou entité de
 * rattachement hors de son périmètre de terrain. 403
 * `DOCUMENTS.FORBIDDEN_FOR_ROLE` : c'est un refus d'autorisation, pas une
 * erreur de saisie.
 */
export function assertCollectorMayUpload(input: {
  kind: DocumentKind;
  mimeType: string;
  relatedEntityType?: RelatedEntityType | null;
}): void {
  const allowedMimes = COLLECTOR_UPLOAD_POLICY[input.kind];
  if (!allowedMimes) {
    throw new DomainError('DOCUMENTS.FORBIDDEN_FOR_ROLE', {
      reason: 'KIND',
      kind: input.kind,
      allowedKinds: COLLECTOR_DOCUMENT_KINDS,
    });
  }
  const mimeType = (input.mimeType ?? '').trim().toLowerCase();
  if (!allowedMimes.includes(mimeType)) {
    throw new DomainError('DOCUMENTS.FORBIDDEN_FOR_ROLE', {
      reason: 'MIME',
      kind: input.kind,
      mimeType,
    });
  }
  if (
    input.relatedEntityType &&
    !COLLECTOR_RELATED_ENTITY_TYPES.includes(input.relatedEntityType)
  ) {
    throw new DomainError('DOCUMENTS.FORBIDDEN_FOR_ROLE', {
      reason: 'RELATED_ENTITY_TYPE',
      relatedEntityType: input.relatedEntityType,
    });
  }
}

/**
 * Un démarcheur ne rattache à ses états des lieux, relevés, mises à jour de
 * maintenance, reçus ou déclarations QUE des pièces de terrain qu'il a
 * lui-même téléversées : ni la photo d'un collègue (réemploi d'un reçu
 * papier), ni une pièce sensible de l'agence qu'un rapport d'état des lieux
 * enverrait ensuite au locataire.
 */
export function isAttachableByCollector(
  document: { kind: string; uploaded_by_user_id: string | null },
  userId: string,
): boolean {
  return (
    document.uploaded_by_user_id === userId &&
    (COLLECTOR_DOCUMENT_KINDS as string[]).includes(document.kind)
  );
}

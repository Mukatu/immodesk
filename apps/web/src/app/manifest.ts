import type { MetadataRoute } from 'next';

/*
 * Couleurs de la charte (src/styles/tokens.css, thème clair) : fond #F4F6F9 (--background)
 * et bleu nuit #0F2A4A (--nuit, couleur de la barre latérale) pour la barre du navigateur.
 * Le manifeste n'a pas de variante sombre : on retient les valeurs du thème clair.
 * L'icône (icon.svg) garde le logo d'origine.
 */
const BACKGROUND_HEX = '#F4F6F9';
const PRIMARY_HEX = '#0F2A4A';

export default function manifest(): MetadataRoute.Manifest {
  return {
    name: 'Immodesk — Gestion locative',
    short_name: 'Immodesk',
    description:
      'Gestion locative pour bailleurs et agences : baux, loyers, quittances et relances, depuis le téléphone.',
    start_url: '/app',
    display: 'standalone',
    orientation: 'portrait',
    lang: 'fr',
    dir: 'ltr',
    background_color: BACKGROUND_HEX,
    theme_color: PRIMARY_HEX,
    /*
     * Icône SVG statique (src/app/icon.svg), et non une génération par
     * `ImageResponse` : celle-ci plantait à chaque requête sous Windows, le
     * chargement de la police par défaut de @vercel/og produisant une URL
     * invalide (`.\file:\C:\...noto-sans...ttf`). Un SVG statique n'a besoin
     * ni de police ni de génération, et reste net à toutes les tailles —
     * d'où `sizes: 'any'`.
     *
     * iOS n'accepte pas le SVG pour l'icône d'écran d'accueil : src/app/apple-icon.png
     * (180x180) le complète, servi par Next sous /apple-icon.png via la convention de
     * fichier. Ce PNG est produit sans dépendance — un PNG n'étant qu'une suite de
     * blocs et un CRC, et zlib étant fourni par Node — plutôt que d'ajouter un outil
     * de génération d'image au projet pour une seule icône.
     */
    icons: [
      // Chrome n'emet `beforeinstallprompt` — donc n'autorise l'installation — que si
      // le manifeste declare un PNG d'au moins 192x192. Le SVG seul et l'icone iOS de
      // 180x180 ne suffisaient pas : l'invite ne s'affichait jamais sur Android.
      {
        src: '/icon-192.png',
        sizes: '192x192',
        type: 'image/png',
      },
      {
        src: '/icon-512.png',
        sizes: '512x512',
        type: 'image/png',
      },
      // Icone « maskable » : la marque est reduite a 60 % et centree, de sorte que les
      // lanceurs Android qui appliquent un masque (cercle, goutte…) ne rognent pas le
      // dessin.
      {
        src: '/icon-maskable-512.png',
        sizes: '512x512',
        type: 'image/png',
        purpose: 'maskable',
      },
      {
        src: '/icon.svg',
        sizes: 'any',
        type: 'image/svg+xml',
      },
      {
        src: '/apple-icon.png',
        sizes: '180x180',
        type: 'image/png',
      },
    ],
  };
}

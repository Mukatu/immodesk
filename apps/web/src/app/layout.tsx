import type { Metadata, Viewport } from 'next';
import './globals.css';

import { AppProviders } from '@/lib/query/providers';

export const metadata: Metadata = {
  title: {
    default: 'Immodesk',
    template: '%s · Immodesk',
  },
  description: 'Immodesk — gestion locative pour agences et bailleurs au Congo-Brazzaville.',
  appleWebApp: {
    capable: true,
    title: 'Immodesk',
    // 'default' plutôt que 'black-translucent' : le contenu ne doit pas passer sous la
    // barre de statut, le bandeau applicatif (header sticky) gère déjà ses propres zones
    // de sécurité (encoche, coins arrondis) au besoin.
    statusBarStyle: 'default',
  },
};

// themeColor doit être déclaré via `viewport` (et non `metadata`) depuis Next 14+.
// Deux valeurs : le thème a un mode clair et un mode sombre (voir src/styles/tokens.css).
// Clair — --background #F4F6F9 ; sombre — .dark --background #0B1D33 (voir src/styles/tokens.css).
export const viewport: Viewport = {
  themeColor: [
    { media: '(prefers-color-scheme: light)', color: '#F4F6F9' },
    { media: '(prefers-color-scheme: dark)', color: '#0B1D33' },
  ],
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="fr" suppressHydrationWarning>
      <body className="min-h-screen bg-background font-sans antialiased">
        <a href="#contenu-principal" className="skip-link">
          Aller au contenu principal
        </a>
        <AppProviders>{children}</AppProviders>
      </body>
    </html>
  );
}

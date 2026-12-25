import { describe, expect, it } from 'vitest';
import { render, screen } from '@testing-library/react';

import { Avatar, AvatarFallback } from '@/components/ui/avatar';
import { Badge } from '@/components/ui/badge';

describe('Rose de la charte', () => {
  it('le compteur est un grand texte gras blanc sur le rose', () => {
    render(<Badge variant="compteur">3</Badge>);
    const badge = screen.getByText('3');
    expect(badge).toHaveClass('bg-rose', 'text-rose-foreground', 'font-extrabold');
    expect(badge.className).toContain('text-[1.1875rem]');
  });

  it("la pastille douce porte du rose encre sur rose doux, jamais d'aplat d'action", () => {
    render(<Badge variant="doux">Info</Badge>);
    expect(screen.getByText('Info')).toHaveClass('bg-rose-doux', 'text-rose-encre');
  });

  it('les initiales sont en rose encre sur rose doux', () => {
    render(
      <Avatar>
        <AvatarFallback>AB</AvatarFallback>
      </Avatar>,
    );
    expect(screen.getByText('AB')).toHaveClass('bg-rose-doux', 'text-rose-encre');
  });
});

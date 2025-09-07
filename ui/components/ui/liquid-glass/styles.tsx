import { tv } from 'tailwind-variants';
import type { GlassStyleVariants } from './types';

export const liquidGlassStyle = tv({
  base: 'relative overflow-hidden rounded-xl border',
  variants: {
    variant: {
      default: 'shadow-lg',
      elevated: 'shadow-2xl shadow-black/25',
      subtle: 'shadow-md'
    },
    intensity: {
      light: 'backdrop-blur-sm',
      medium: 'backdrop-blur-md', 
      strong: 'backdrop-blur-lg'
    },
    theme: {
      light: [
        'bg-white/20 border-white/30',
        'shadow-white/10'
      ],
      dark: [
        'bg-black/20 border-white/10',
        'shadow-black/20'
      ]
    }
  },
  defaultVariants: {
    variant: 'default',
    intensity: 'medium',
    theme: 'light'
  }
});

export const glassOverlayStyle = tv({
  base: 'absolute inset-0 pointer-events-none',
  variants: {
    theme: {
      light: [
        'bg-gradient-to-br from-white/10 via-transparent to-transparent'
      ],
      dark: [
        'bg-gradient-to-br from-white/5 via-transparent to-black/10'
      ]
    }
  }
});

export const refractionBorderStyle = tv({
  base: 'absolute inset-0 rounded-xl pointer-events-none',
  variants: {
    theme: {
      light: [
        'bg-gradient-to-r from-pink-500/20 via-purple-500/20 via-blue-500/20 via-green-500/20 via-yellow-500/20 to-red-500/20',
        'bg-[length:200%_200%] animate-pulse'
      ],
      dark: [
        'bg-gradient-to-r from-cyan-400/15 via-blue-500/15 via-purple-500/15 via-pink-500/15 to-cyan-400/15',
        'bg-[length:200%_200%] animate-pulse'
      ]
    },
    variant: {
      default: 'opacity-60',
      elevated: 'opacity-80',
      subtle: 'opacity-40'
    }
  }
});

export const innerGlowStyle = tv({
  base: 'absolute inset-px rounded-xl pointer-events-none',
  variants: {
    theme: {
      light: [
        'bg-gradient-to-t from-transparent via-white/10 to-white/20'
      ],
      dark: [
        'bg-gradient-to-t from-transparent via-white/5 to-white/10'
      ]
    },
    intensity: {
      light: 'opacity-50',
      medium: 'opacity-70',
      strong: 'opacity-90'
    }
  }
});

export const contentWrapperStyle = tv({
  base: 'relative z-10',
  variants: {
    theme: {
      light: 'text-gray-900',
      dark: 'text-white'
    }
  }
});
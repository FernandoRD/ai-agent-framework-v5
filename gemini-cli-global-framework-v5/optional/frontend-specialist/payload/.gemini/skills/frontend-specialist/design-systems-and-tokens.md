# Design Systems e Tokens Multiplataforma

Este guia estabelece a arquitetura de **Design Tokens** e padrões de engenharia para Design Systems escaláveis, consistentes e com suporte nativo a múltiplos temas (Dark/Light/High Contrast) e plataformas (Web, iOS, Android).

---

## 1. Arquitetura de Camadas de Tokens

Para garantir manutenibilidade e flexibilidade, os tokens de design são organizados em três camadas hierárquicas segundo a especificação W3C DTCG (*Design Tokens Community Group*):

```
┌────────────────────────────────────────────────────────┐
│ 1. Tokens Globais / Core (Valores puros e paletas)    │
│    Ex: blue-500: #2563EB, space-4: 16px, rad-md: 8px   │
└──────────────────────────┬─────────────────────────────┘
                           │ referenciam
┌──────────────────────────▼─────────────────────────────┐
│ 2. Tokens Semânticos / Alias (Significado contextual)  │
│    Ex: surface-primary, text-muted, border-interactive │
└──────────────────────────┬─────────────────────────────┘
                           │ aplicam
┌──────────────────────────▼─────────────────────────────┐
│ 3. Tokens de Componente (Escopo restrito)              │
│    Ex: button-primary-bg, modal-elevation-shadow       │
└────────────────────────────────────────────────────────┘
```

### Exemplo em JSON (Padrão W3C DTCG):

```json
{
  "color": {
    "core": {
      "blue": {
        "500": { "$value": "#2563eb", "$type": "color" },
        "600": { "$value": "#1d4ed8", "$type": "color" }
      },
      "neutral": {
        "0": { "$value": "#ffffff", "$type": "color" },
        "900": { "$value": "#0f172a", "$type": "color" }
      }
    },
    "semantic": {
      "surface": {
        "canvas": { "$value": "{color.core.neutral.0}", "$type": "color" },
        "subtle": { "$value": "{color.core.neutral.50}", "$type": "color" }
      },
      "interactive": {
        "default": { "$value": "{color.core.blue.500}", "$type": "color" },
        "hover": { "$value": "{color.core.blue.600}", "$type": "color" }
      }
    }
  }
}
```

---

## 2. Escalas Padronizadas de Tokens

### A. Escala de Espaçamento (8pt Grid System)
Todos os layouts respeitam uma malha dimensional estrita:
- `space-0`: `0px`
- `space-1`: `4px` (0.25rem - meia unidade, uso para micro-ajustes de ícones e badges)
- `space-2`: `8px` (0.5rem - base)
- `space-3`: `12px` (0.75rem)
- `space-4`: `16px` (1rem)
- `space-6`: `24px` (1.5rem)
- `space-8`: `32px` (2rem)
- `space-12`: `48px` (3rem)
- `space-16`: `64px` (4rem)

### B. Escala Tipográfica Modular e Fluida
Utilização de escala tipo *Major Third* (1.25) combinada com funções `clamp()` para transição fluida entre telas:

```css
:root {
  --font-family-sans: system-ui, -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
  --font-family-mono: 'JetBrains Mono', 'Fira Code', Menlo, monospace;

  /* Escala Modular Fluida: clamp(min, val, max) */
  --text-xs: clamp(0.75rem, 0.7rem + 0.25vw, 0.8125rem);    /* 12px -> 13px */
  --text-sm: clamp(0.875rem, 0.8rem + 0.35vw, 0.9375rem);   /* 14px -> 15px */
  --text-base: clamp(1rem, 0.95rem + 0.25vw, 1.125rem);      /* 16px -> 18px */
  --text-lg: clamp(1.125rem, 1.05rem + 0.4vw, 1.35rem);     /* 18px -> 21.6px */
  --text-xl: clamp(1.25rem, 1.15rem + 0.5vw, 1.625rem);     /* 20px -> 26px */
  --text-2xl: clamp(1.5rem, 1.35rem + 0.75vw, 2.03rem);     /* 24px -> 32.5px */
  --text-3xl: clamp(1.875rem, 1.65rem + 1.15vw, 2.54rem);   /* 30px -> 40.6px */

  --line-height-tight: 1.15;
  --line-height-normal: 1.5;
  --line-height-relaxed: 1.75;
}
```

### C. Elevação, Sombras e Raios de Borda (Border Radii)
```css
:root {
  --radius-sm: 4px;
  --radius-md: 8px;
  --radius-lg: 12px;
  --radius-xl: 16px;
  --radius-full: 9999px;

  /* Sombras em camadas: sombra ambiente difusa + sombra direcional */
  --elevation-1: 0 1px 2px 0 rgb(0 0 0 / 0.05);
  --elevation-2: 0 4px 6px -1px rgb(0 0 0 / 0.10), 0 2px 4px -2px rgb(0 0 0 / 0.10);
  --elevation-3: 0 10px 15px -3px rgb(0 0 0 / 0.10), 0 4px 6px -4px rgb(0 0 0 / 0.10);
  --elevation-4: 0 20px 25px -5px rgb(0 0 0 / 0.10), 0 8px 10px -6px rgb(0 0 0 / 0.10);
}
```

### D. Tokens de Movimento e Física de Molas (Spring Motion)
```css
:root {
  /* Durações temporais */
  --motion-duration-instant: 100ms;
  --motion-duration-fast: 200ms;
  --motion-duration-normal: 300ms;
  --motion-duration-slow: 500ms;

  /* Curvas de aceleração */
  --motion-ease-out: cubic-bezier(0.16, 1, 0.3, 1);     /* Desaceleração natural */
  --motion-ease-in-out: cubic-bezier(0.65, 0, 0.35, 1); /* Transições de estado */
  --motion-spring: linear(0, 0.006, 0.025, 0.057, 0.101, 0.158, 0.225, 0.301, 0.384, 0.472, 0.562, 0.652, 0.738, 0.817, 0.887, 0.945, 0.989, 1.018, 1.033, 1.036, 1.029, 1.015, 1);
}

/* Suporte mandatário a usuários com redução de movimento */
@media (prefers-reduced-motion: reduce) {
  *, *::before, *::after {
    animation-duration: 0.01ms !important;
    animation-iteration-count: 1 !important;
    transition-duration: 0.01ms !important;
  }
}
```

---

## 3. Dark Mode e Alto Contraste (High Contrast)

Ao implementar Dark Mode, não inverta cores mecanicamente. Adote os seguintes princípios visuais:
1. **Redução de Saturação**: Superfícies escuras causam vibração visual quando combinadas com cores excessivamente saturadas. Reduza o chroma em 10-15%.
2. **Elevação por Luminância Tonal**: Em telas escuras, sombras são quase invisíveis. A elevação z-index é percebida aumentando levemente o brilho da superfície (`#121212` para base -> `#1e1e1e` para cards -> `#2c2c2c` para modais).
3. **Alto Contraste Acessível**: Atenda a `@media (prefers-contrast: more)` reforçando bordas e elevando taxas de contraste para >= 7:1 (WCAG AAA).

```css
[data-theme="light"] {
  --color-canvas: #ffffff;
  --color-surface: #f8fafc;
  --color-surface-elevated: #ffffff;
  --color-border: #e2e8f0;
  --color-text-primary: #0f172a;
  --color-text-secondary: #475569;
  --color-interactive: #2563eb;
  --color-interactive-text: #ffffff;
}

[data-theme="dark"] {
  --color-canvas: #090d16;
  --color-surface: #131b2e;
  --color-surface-elevated: #1e293b;
  --color-border: #334155;
  --color-text-primary: #f8fafc;
  --color-text-secondary: #94a3b8;
  --color-interactive: #3b82f6;
  --color-interactive-text: #ffffff;
}

@media (prefers-contrast: more) {
  :root {
    --color-border: #000000;
  }
  [data-theme="dark"] {
    --color-border: #ffffff;
    --color-text-secondary: #f1f5f9;
  }
}
```

---

## 4. Pipeline de Sincronização de Tokens (Style Dictionary)

Utilize **Style Dictionary** para compilar a fonte única de verdade dos tokens em artefatos específicos para cada plataforma cliente:

```javascript
// style-dictionary.config.js
module.exports = {
  source: ['tokens/**/*.json'],
  platforms: {
    css: {
      transformGroup: 'css',
      buildPath: 'dist/css/',
      files: [{
        destination: 'variables.css',
        format: 'css/variables',
        options: { outputReferences: true }
      }]
    },
    tailwind: {
      transformGroup: 'js',
      buildPath: 'dist/tailwind/',
      files: [{
        destination: 'tokens.tailwind.js',
        format: 'javascript/module-flat'
      }]
    },
    ios: {
      transformGroup: 'ios-swift',
      buildPath: 'dist/ios/',
      files: [{
        destination: 'DesignTokens.swift',
        format: 'ios-swift/class.swift'
      }]
    },
    android: {
      transformGroup: 'compose',
      buildPath: 'dist/android/',
      files: [{
        destination: 'DesignTokens.kt',
        format: 'compose/object'
      }]
    }
  }
};
```

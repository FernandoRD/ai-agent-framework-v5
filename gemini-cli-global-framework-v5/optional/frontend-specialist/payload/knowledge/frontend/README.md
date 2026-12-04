# Base de Conhecimento Local: Frontend & UX/UI

Este diretório contém decisões arquiteturais de interface, especificações de design tokens de referência e blueprints de componentes acessíveis reutilizáveis para o projeto.

---

## 1. Diretrizes para Registros de Decisão Arquitetural (ADRs de UI)

Toda decisão estrutural relevante de frontend (escolha de biblioteca de componentes, migração de bundler, adoção de framework CSS ou estratégia de estado global) deve ser registrada formalmente em `knowledge/frontend/adr/` seguindo o formato:
1. **Título**: Ex: `ADR-004: Adoção do TanStack Query para Gerenciamento de Cache de Servidor`.
2. **Contexto**: O problema ou desafio enfrentado (ex.: re-renders excessivos causados por Redux para dados de API).
3. **Decisão**: A tecnologia ou padrão adotado e o escopo de aplicação.
4. **Consequências**: Benefícios alcançados, custos de migração, trade-offs aceitos e diretrizes de manutenção.

---

## 2. Blueprints de Componentes Acessíveis

### A. Botão Acessível Universal (`AccessibleButton`)
Suporta estados de carregamento assíncrono sem perder o foco do teclado e garante acessibilidade para botões com apenas ícone:

```tsx
import * as React from 'react';

export interface ButtonProps extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  isLoading?: boolean;
  loadingText?: string;
  variant?: 'primary' | 'secondary' | 'danger' | 'ghost';
  ariaLabel?: string;
}

export const Button = React.forwardRef<HTMLButtonElement, ButtonProps>(
  ({ children, isLoading, loadingText, variant = 'primary', ariaLabel, disabled, className, ...props }, ref) => {
    return (
      <button
        ref={ref}
        disabled={disabled || isLoading}
        aria-busy={isLoading}
        aria-label={ariaLabel}
        className={`inline-flex min-h-[44px] min-w-[44px] items-center justify-center gap-2 rounded-lg px-4 py-2 font-medium transition focus:outline-none focus:ring-2 focus:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50 btn-${variant} ${className ?? ''}`}
        {...props}
      >
        {isLoading && (
          <svg className="h-4 w-4 animate-spin text-current" viewBox="0 0 24 24" fill="none">
            <circle className="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4" />
            <path className="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4z" />
          </svg>
        )}
        <span>{isLoading && loadingText ? loadingText : children}</span>
      </button>
    );
  }
);
Button.displayName = 'Button';
```

---

### B. Diálogo Modal com Retenção de Foco e Fechamento com `Esc`
Segue estritamente as diretrizes WAI-ARIA Modal Dialog 1.2:
- Atributos `role="dialog"` e `aria-modal="true"`.
- Vinculação com título via `aria-labelledby` e descrição via `aria-describedby`.
- Tecla `Escape` fecha a janela.
- Foco inicial posicionado no primeiro elemento interativo; foco restrito à janela (*Focus Trap*).
- Restauração automática do foco no elemento de origem após o fechamento.

---

### C. Combobox / Autocomplete Acessível
Padrão ARIA 1.2 Combobox com lista suspensa:
- `role="combobox"` com `aria-expanded`, `aria-autocomplete="list"` e `aria-controls="popup-list"`.
- Navegação por teclado: Setas `Cima` e `Baixo` alteram o item ativo usando `aria-activedescendant`.
- `Enter` seleciona a opção atual; `Escape` recolhe a lista.
- Anúncio de quantidade de resultados encontrados via `aria-live="polite"`.

---

### D. Tabela de Dados Responsiva com Scroll Horizontal e Colunas Fixas
Garante boa usabilidade em dispositivos móveis sem quebrar o layout da tela:

```html
<div class="relative overflow-x-auto shadow-sm rounded-lg border border-border" tabindex="0" role="region" aria-label="Tabela de Usuários com rolagem horizontal">
  <table class="w-full text-left text-sm text-text-primary">
    <thead class="bg-surface-subtle text-xs uppercase text-text-secondary border-b border-border">
      <tr>
        <th scope="col" class="px-6 py-3 font-semibold">Nome</th>
        <th scope="col" class="px-6 py-3 font-semibold">E-mail</th>
        <th scope="col" class="px-6 py-3 font-semibold">Função</th>
        <th scope="col" class="px-6 py-3 font-semibold text-right">Ações</th>
      </tr>
    </thead>
    <tbody class="divide-y divide-border bg-surface">
      <tr class="hover:bg-surface-subtle/50 transition">
        <td class="px-6 py-4 font-medium">Maria Silva</td>
        <td class="px-6 py-4">maria@exemplo.com</td>
        <td class="px-6 py-4"><span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-blue-100 text-blue-800">Admin</span></td>
        <td class="px-6 py-4 text-right">
          <button class="text-interactive hover:underline focus:outline-none focus:ring-1 focus:ring-interactive" aria-label="Editar Maria Silva">Editar</button>
        </td>
      </tr>
    </tbody>
  </table>
</div>
```

---

## 3. Checklist de Verificação Antes da Publicação

Execute no terminal antes de submeter alterações de frontend:

```bash
# 1. Checagem estática de código e tipos
pnpm lint && pnpm tsc --noEmit

# 2. Testes unitários e de acessibilidade com jest-axe
pnpm test

# 3. Auditoria automatizada de acessibilidade via CLI
npx axe-core-cli http://localhost:3000 --exit

# 4. Build de produção e verificação de bundle budget
pnpm build
```

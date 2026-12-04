# Arquitetura de Componentes e Gerenciamento de Estado

Este guia consolida as melhores práticas para arquitetura de componentes modernos, separação entre renderização no servidor e no cliente, padrões *Headless UI*, gerenciamento de estado previsível e validação robusta de formulários.

---

## 1. Padrões de Composição e Headless UI

### A. Separação de Responsabilidades (Headless UI)
Evite acoplar lógica comportamental, acessibilidade (WAI-ARIA) e gerenciamento de foco com estilos visuais. Utilize primitivos *headless* (Radix UI, React Aria, Floating UI):

```tsx
// Exemplo: Dialog Component com Composição de Primitivos Radix UI
import * as React from 'react';
import * as DialogPrimitive from '@radix-ui/react-dialog';
import { Cross2Icon } from '@radix-ui/react-icons';

export const Modal = ({ trigger, title, description, children }: {
  trigger: React.ReactNode;
  title: string;
  description?: string;
  children: React.ReactNode;
}) => (
  <DialogPrimitive.Root>
    <DialogPrimitive.Trigger asChild>
      {trigger}
    </DialogPrimitive.Trigger>
    <DialogPrimitive.Portal>
      <DialogPrimitive.Overlay className="fixed inset-0 z-50 bg-black/50 backdrop-blur-sm transition-opacity" />
      <DialogPrimitive.Content 
        className="fixed left-1/2 top-1/2 z-50 w-full max-w-lg -translate-x-1/2 -translate-y-1/2 rounded-xl bg-surface-elevated p-6 shadow-xl focus:outline-none"
        aria-describedby={description ? 'modal-description' : undefined}
      >
        <DialogPrimitive.Title className="text-xl font-semibold text-text-primary">
          {title}
        </DialogPrimitive.Title>
        {description && (
          <DialogPrimitive.Description id="modal-description" className="mt-2 text-sm text-text-secondary">
            {description}
          </DialogPrimitive.Description>
        )}
        <div className="mt-4">{children}</div>
        <DialogPrimitive.Close asChild>
          <button 
            className="absolute right-4 top-4 rounded-full p-2 text-text-secondary hover:bg-surface-subtle focus:ring-2 focus:ring-interactive"
            aria-label="Fechar janela"
          >
            <Cross2Icon className="h-4 w-4" />
          </button>
        </DialogPrimitive.Close>
      </DialogPrimitive.Content>
    </DialogPrimitive.Portal>
  </DialogPrimitive.Root>
);
```

### B. Padrão Composto (Compound Components)
Permite flexibilidade estrutural sem prop drilling:

```tsx
export function Card({ children, className }: React.ComponentProps<'div'>) {
  return <div className={`rounded-xl border border-border bg-surface p-6 ${className ?? ''}`}>{children}</div>;
}
Card.Header = function CardHeader({ children }: React.ComponentProps<'header'>) {
  return <header className="mb-4 flex items-center justify-between">{children}</header>;
};
Card.Body = function CardBody({ children }: React.ComponentProps<'div'>) {
  return <div className="space-y-2">{children}</div>;
};
Card.Footer = function CardFooter({ children }: React.ComponentProps<'footer'>) {
  return <footer className="mt-6 flex justify-end gap-3 border-t border-border pt-4">{children}</footer>;
};
```

---

## 2. Divisão de Fronteiras: Server Components (RSC) vs. Client Components

No ecossistema Next.js App Router e React 19:

| Critério | Server Component (Padrão) | Client Component (`"use client"`) |
|---|---|---|
| **Ambiente de Execução** | Apenas no servidor (Node/Edge) | Servidor (SSR inicial) + Hidratação no Navegador |
| **Acesso a Dados** | Acesso direto a bancos, APIs internas e segredos | Chamadas via Server Actions ou rotas HTTP |
| **Tamanho do Bundle JS** | 0 KB enviado ao cliente | Adiciona peso de download e hidratação JS |
| **Casos de Uso** | Layouts estruturais, SEO, listagens estáticas | Eventos (`onClick`, `onChange`), `useState`, hooks de browser |

### Regra de Ouro da Composição:
Envie Server Components como `children` para Client Components para evitar que a árvore filha seja forçada a ser renderizada no cliente:

```tsx
// app/dashboard/layout.tsx (Server Component)
import { ClientSidebar } from './client-sidebar';
import { ServerUserData } from './server-user-data';

export default function Layout({ children }: { children: React.ReactNode }) {
  return (
    <div className="flex min-h-screen">
      <ClientSidebar>
        {/* Passado como slot/children: preserva execução no servidor */}
        <ServerUserData />
      </ClientSidebar>
      <main className="flex-1 p-8">{children}</main>
    </div>
  );
}
```

---

## 3. Matriz de Gerenciamento de Estado

Não utilize uma única biblioteca global para resolver tipos de estado fundamentalmente diferentes:

| Tipo de Estado | Exemplo | Solução Recomendada |
|---|---|---|
| **Estado Local de UI** | Accordion aberto, tooltip visível, toggle | `useState`, `useReducer` nativos |
| **Estado da URL** | Filtros de busca, paginação, tab ativa | Parâmetros de consulta (`URLSearchParams`, `nuqs`) |
| **Cache de Servidor / Rede** | Usuários logados, listagem de produtos, queries | **TanStack Query** (React Query) / SWR |
| **Estado Global do Cliente** | Tema atual, carrinho de compras temporário, preferências | **Zustand** ou **Jotai** |
| **Reatividade de Alto Desempenho** | Valores de canvas, nós de grafos, streaming de alta frequência | **Signals** (Preact Signals / `@preact/signals-react`) |

### Exemplo: TanStack Query com Mutações Otimistas

```tsx
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';

export function useTasks() {
  const queryClient = useQueryClient();

  const query = useQuery({
    queryKey: ['tasks'],
    queryFn: async () => {
      const res = await fetch('/api/tasks');
      if (!res.ok) throw new Error('Falha ao carregar tarefas');
      return res.json() as Promise<Task[]>;
    },
    staleTime: 1000 * 60 * 5, // 5 minutos sem refetch desnecessário
  });

  const mutation = useMutation({
    mutationFn: (newTask: NewTask) => fetch('/api/tasks', {
      method: 'POST',
      body: JSON.stringify(newTask),
      headers: { 'Content-Type': 'application/json' }
    }),
    onMutate: async (newTask) => {
      await queryClient.cancelQueries({ queryKey: ['tasks'] });
      const previous = queryClient.getQueryData<Task[]>(['tasks']);
      // Atualização otimista imediata na UI
      queryClient.setQueryData<Task[]>(['tasks'], (old = []) => [
        ...old,
        { ...newTask, id: 'temp-' + Date.now() }
      ]);
      return { previous };
    },
    onError: (_err, _newTask, context) => {
      // Rollback se falhar
      if (context?.previous) queryClient.setQueryData(['tasks'], context.previous);
    },
    onSettled: () => {
      queryClient.invalidateQueries({ queryKey: ['tasks'] });
    }
  });

  return { ...query, addTask: mutation.mutate };
}
```

---

## 4. Formulários Acessíveis e Validação com Schema (Zod + React Hook Form)

Evite formulários não-controlados sem validação de schema ou controlados com re-render de toda a tela a cada tecla digitada:

```tsx
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';

const userProfileSchema = z.object({
  fullName: z.string().min(3, 'O nome deve conter pelo menos 3 caracteres'),
  email: z.string().email('Endereço de e-mail inválido'),
  role: z.enum(['admin', 'editor', 'viewer'], { message: 'Selecione uma função' }),
});

type UserProfileInput = z.infer<typeof userProfileSchema>;

export function ProfileForm({ onSubmit }: { onSubmit: (data: UserProfileInput) => void }) {
  const {
    register,
    handleSubmit,
    formState: { errors, isSubmitting },
  } = useForm<UserProfileInput>({
    resolver: zodResolver(userProfileSchema),
    mode: 'onBlur',
  });

  return (
    <form onSubmit={handleSubmit(onSubmit)} className="space-y-4" noValidate>
      <div>
        <label htmlFor="fullName" className="block text-sm font-medium text-text-primary">
          Nome Completo
        </label>
        <input
          id="fullName"
          type="text"
          {...register('fullName')}
          aria-invalid={errors.fullName ? 'true' : 'false'}
          aria-describedby={errors.fullName ? 'fullName-error' : undefined}
          className="mt-1 block w-full rounded-md border border-border bg-surface px-3 py-2 text-text-primary focus:border-interactive focus:outline-none focus:ring-1 focus:ring-interactive"
        />
        {errors.fullName && (
          <p id="fullName-error" role="alert" className="mt-1 text-sm text-red-600">
            {errors.fullName.message}
          </p>
        )}
      </div>

      <button
        type="submit"
        disabled={isSubmitting}
        aria-busy={isSubmitting}
        className="inline-flex min-h-[44px] items-center justify-center rounded-lg bg-interactive px-4 py-2 font-medium text-white transition hover:bg-interactive-hover disabled:opacity-50"
      >
        {isSubmitting ? 'Salvando...' : 'Salvar Alterações'}
      </button>
    </form>
  );
}
```

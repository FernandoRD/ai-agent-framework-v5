# Guia de Troubleshooting Frontend e UX/UI

Este guia fornece árvores de diagnóstico e procedimentos práticos para investigar e solucionar os problemas mais críticos e recorrentes em desenvolvimento frontend moderno.

---

## 1. Cumulative Layout Shift (CLS > 0.1)

### Sintoma
Elementos saltam repentinamente na tela durante o carregamento da página, prejudicando a pontuação Core Web Vitals e causando cliques errôneos.

### Árvore de Diagnóstico
1. **Imagens ou Mídias sem Proporção Definida**:
   - *Causa*: O navegador renderiza o container com altura 0 até que os bytes da imagem sejam baixados.
   - *Solução*: Declare atributos explícitos `width` e `height` no HTML, ou use a propriedade CSS `aspect-ratio`:
     ```html
     <!-- Correto: Permite que o browser reserve o espaço exato antes do download -->
     <img src="/banner.webp" width="1200" height="630" alt="Banner" class="w-full h-auto aspect-[1200/630]" />
     ```
2. **Fontes Web Causando FOIT / FOUT (Flash of Unstyled Text)**:
   - *Causa*: A fonte de fallback tem dimensões diferentes da fonte customizada, expandindo ou comprimindo parágrafos ao carregar.
   - *Solução*: Ajuste a fonte de fallback com métricas de substituição (`size-adjust`, `ascent-override`, `descent-override`), ou use ferramentas integradas como `next/font` do Next.js.
3. **Injeção Dinâmica de Conteúdo (Anúncios, Banners, Notificações)**:
   - *Causa*: Componentes inseridos acima do conteúdo visível empurram o layout para baixo.
   - *Solução*: Reserve previamente a altura mínima via CSS (`min-height: 250px`) ou use Skeleton Loaders dimensionados com precisão.

---

## 2. Erro de Hidratação (Hydration Mismatch)

### Sintoma
No console do navegador: `Warning: Text content did not match. Server: "X" Client: "Y"` ou `Hydration failed because the initial UI does not match what was rendered on the server`.

### Árvore de Diagnóstico
1. **Acesso a Variáveis do Navegador na Fase de Renderização**:
   - *Causa*: Código acessando `window`, `localStorage`, `navigator.userAgent` durante a execução inicial do componente.
   - *Solução*: Mova leituras exclusivas do cliente para `useEffect` ou use hooks de montagem:
     ```tsx
     const [isClient, setIsClient] = React.useState(false);
     React.useEffect(() => { setIsClient(true); }, []);
     if (!isClient) return <Skeleton />;
     return <div>{window.innerWidth}px</div>;
     ```
2. **Formatação de Datas e Moedas com Fuso Horário Diferente**:
   - *Causa*: O servidor roda em UTC e o navegador do usuário roda em America/Sao_Paulo (`new Date().toLocaleDateString()`).
   - *Solução*: Fixe explicitamente a localidade e o fuso horário (`timeZone: 'UTC'`), ou formate após a hidratação no cliente.
3. **Aninhamento Inválido de Elementos HTML**:
   - *Causa*: O navegador corrige o DOM automaticamente (ex.: inserindo um `<div>` dentro de um `<p>`, ou uma tag `<tr>` diretamente dentro de `<table>` sem `<tbody>`), gerando discrepância com o Virtual DOM.
   - *Solução*: Respeite estritamente as regras de aninhamento da especificação HTML5.

---

## 3. Conflitos de Z-Index e Stacking Context (Contexto de Empilhamento)

### Sintoma
Um modal, tooltip ou dropdown tem `z-index: 99999`, mas continua aparecendo atrás de outro elemento na página.

### Árvore de Diagnóstico
1. **Criação de Novo Contexto de Empilhamento no Pai**:
   - Um elemento pai com qualquer uma das propriedades abaixo cria um novo Stacking Context isolado. Todo `z-index` dos filhos fica restrito àquele contexto e não concorre com elementos externos:
     - `opacity` menor que 1
     - `transform`, `filter`, `perspective`, `clip-path`
     - `backdrop-filter`
     - `contain: layout` ou `isolation: isolate`
     - `will-change` apontando para qualquer uma dessas propriedades
2. **Procedimento de Solução**:
   - **Renderização via Portal**: Renderize overlays, modais, tooltips e menus suspensos diretamente no `document.body` utilizando `createPortal` (ou primitivos Radix UI com `<Dialog.Portal>`).
   - **Isolamento Explícito**: Utilize `isolation: isolate` no contêiner que precisa delimitar seus filhos, evitando contaminação global de índices.

---

## 4. Cascatas de Re-render e Gargalos de Desempenho (INP Alto)

### Sintoma
A digitação em um formulário trava o navegador, ou a abertura de um painel gera travamentos (INP > 200ms).

### Árvore de Diagnóstico
1. **Re-render por Objeto de Contexto Único**:
   - *Causa*: Um único `Context.Provider` contendo tanto o estado volumoso quanto as funções de disparo (dispatch).
   - *Solução*: Divida o contexto em dois (`StateContext` e `DispatchContext`), ou migre o estado compartilhado para bibliotecas com seletores finos como **Zustand**:
     ```tsx
     // Apenas re-renderiza quando userName sofrer alteração
     const userName = useUserStore(state => state.userName);
     ```
2. **Renderização de Listas Grandes sem Virtualização**:
   - *Causa*: Renderizar 1000 nós no DOM sobrecarrega a thread de layout e cálculo de estilo.
   - *Solução*: Use virtualização de janelas com `@tanstack/react-virtual`.
3. **Travamento por Tarefas Longas (Long Tasks > 50ms)**:
   - *Causa*: Processamento pesado ou ordenação síncrona na thread principal durante eventos de usuário.
   - *Solução*: Divida o trabalho com `scheduler.yield()` ou `setTimeout(0)`, ou delegue a um Web Worker.

---

## 5. Falhas de Acessibilidade (Focus Trap e Contraste)

### Árvore de Diagnóstico
1. **Modal Aberto sem Retenção de Foco**:
   - O usuário pressiona `Tab` e o foco navega para links ocultos atrás do backdrop.
   - *Solução*: Implemente loop de foco circular (`focus-trap-react` ou primitivo de diálogo acessível) e restaure o foco no elemento acionador ao fechar (`previousActiveElement.focus()`).
2. **Elementos Clicáveis sem Nome Acessível**:
   - Botões que contêm apenas um ícone SVG são lidos como vazios por leitores de tela.
   - *Solução*: Adicione sempre `aria-label="Descrição da ação"` ou um span invisível com classe de leitor de tela (`sr-only`).
3. **Contraste de Cores Insuficiente**:
   - Textos cinzas claros (`#94A3B8`) sobre fundo branco falham no critério WCAG AA (requer >= 4.5:1).
   - *Solução*: Inspecione com a aba *Accessibility* do Chrome/Firefox DevTools e use `--color-text-secondary: #475569` (contraste ~5.4:1).

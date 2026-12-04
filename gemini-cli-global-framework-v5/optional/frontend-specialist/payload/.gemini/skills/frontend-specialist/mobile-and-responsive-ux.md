# UX Mobile e Engenharia de Interfaces Responsivas

Este guia orienta o desenvolvimento de interfaces com foco prioritário em dispositivos móveis (*Mobile-First*), ergonomia de toque, estratégias modernas de layout responsivo (Container Queries e Subgrid), insets de tela (Safe Area) e transição fluida entre aplicações web e nativas.

---

## 1. Princípios de Design Mobile-First e Ergonomia

1. **Zona do Polegar (Thumb Zone Ergonomics)**:
   - Em smartphones, ~75% das interações ocorrem com uma única mão.
   - Ações frequentes e primárias (navegação principal, filtros, submissão) pertencem ao terço inferior da tela.
   - Ações destrutivas ou raras podem residir no topo da tela, fora da zona confortável de toque acidental.
2. **Dimensionamento de Alvos de Toque (Touch Targets)**:
   - **Android Material Design 3**: Mínimo de **48 x 48 dp**.
   - **iOS Human Interface Guidelines**: Mínimo de **44 x 44 pt**.
   - **WCAG 2.2 Critério 2.5.8**: Mínimo de **24 x 24 px** para o elemento visual, com espaçamento livre ao redor garantindo pelo menos **48px** de área de clique desimpedida.
   - Aplique sempre `touch-action: manipulation` para eliminar atrasos de 300ms em toques duplos.

---

## 2. Estratégias Modernas de Layout: Container Queries e Modern CSS Grid

Abandone o acoplamento exclusivo à largura total da janela (*viewport*). Componentes reutilizáveis devem responder ao espaço disponível em seu contêiner pai.

### A. Container Queries (Component-Driven Responsiveness)

```css
/* Define o elemento pai como contexto de contêiner */
.card-container {
  container-type: inline-size;
  container-name: userCard;
}

/* O componente adapta sua estrutura ao contêiner, não à tela inteira */
.card {
  display: flex;
  flex-direction: column;
  gap: var(--space-3);
}

@container userCard (min-width: 480px) {
  .card {
    flex-direction: row;
    align-items: center;
    gap: var(--space-6);
  }
}
```

### B. Grid Fluido com Subgrid

```css
.grid-catalog {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(min(100%, 280px), 1fr));
  gap: var(--space-4);
}

/* Alinhamento perfeito de títulos e botões em cards de altura variável */
.grid-item-card {
  display: grid;
  grid-template-rows: subgrid;
  grid-row: span 3;
}
```

---

## 3. Safe Area Insets e Viewport Dinâmico

Em dispositivos modernos com entalhes (notches), barras de gestos e barras de endereço dinâmicas em navegadores móveis (Safari iOS, Chrome Android), o uso de `100vh` causa saltos e cortes de interface.

### A. Viewport Units Dinâmicos
- `100svh` (*Small Viewport Height*): Altura com barras do navegador totalmente expandidas.
- `100lvh` (*Large Viewport Height*): Altura com barras do navegador recolhidas.
- `100dvh` (*Dynamic Viewport Height*): Ajusta-se dinamicamente conforme o usuário rola a página.

```css
/* Garante que o layout ocupe a altura visível real sem corte no Safari Mobile */
.screen-container {
  min-height: 100dvh;
}
```

### B. Safe Area Insets para Web e PWA

No `index.html`, habilite a extensão de tela sob o entalhe:
```html
<meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover">
```

No CSS, proteja barras de navegação inferiores e superiores:
```css
.bottom-navigation {
  position: fixed;
  bottom: 0;
  left: 0;
  right: 0;
  padding-bottom: calc(var(--space-2) + env(safe-area-inset-bottom, 0px));
  padding-top: var(--space-2);
  background-color: var(--color-surface);
  border-top: 1px solid var(--color-border);
}

.header-top {
  padding-top: env(safe-area-inset-top, 0px);
}
```

### C. Tratamento em React Native
```tsx
import { SafeAreaProvider, useSafeAreaInsets } from 'react-native-safe-area-context';

export function MobileTabBar() {
  const insets = useSafeAreaInsets();
  return (
    <View style={{ paddingBottom: insets.bottom, height: 60 + insets.bottom, backgroundColor: '#fff' }}>
      {/* Navegação inferior adaptada */}
    </View>
  );
}
```

---

## 4. Padrões de Navegação Móvel e Gestos

1. **Bottom Sheet (Folha Inferior)**:
   - Substitui diálogos modais centralizados em telas móveis.
   - Comportamento esperado:
     - Arraste para baixo para fechar (*drag to dismiss*).
     - Pontos de parada (*snap points*, ex.: 50% e 90% da tela).
     - Bloqueio de rolagem do conteúdo de fundo (*scroll lock*).
     - Focus trap ativo e fechamento via botão acessível ou gesto.
2. **Bottom Navigation (Barra de Abas Inferior)**:
   - Limitada a 3 a 5 destinos principais.
   - Rótulos de texto visíveis abaixo dos ícones para clareza e acessibilidade.
   - Destino ativo destacado com contraste visual e indicador de estado `aria-selected="true"`.
3. **Prevenção de Conflitos de Teclado (Keyboard Avoidance)**:
   - Em formulários móveis, inputs no terço inferior da tela são cobertos pelo teclado virtual.
   - Utilize rolagem automática para o input ativo (`scrollIntoView({ behavior: 'smooth', block: 'center' })` na Web, ou `KeyboardAvoidingView` no React Native).

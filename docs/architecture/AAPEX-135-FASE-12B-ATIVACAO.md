# AAPEx 1.3.5 — Fase 12-B: decisões empresariais e ativação operacional

> # BACKFILL CONCLUÍDO · GESTÃO ASSISTIDA ATIVADA
>
> As decisões pendentes foram tomadas pelo responsável em 02/08/2026 e registradas em
> [`AAPEX-135-DECISOES-EMPRESARIAIS.md §9`](../business/AAPEX-135-DECISOES-EMPRESARIAIS.md).
> O backfill do catálogo legado foi executado em `plnbgdabciwygsmnyddy` e é
> **comprovadamente idempotente**. Nenhum valor empresarial foi arbitrado: metas,
> tolerâncias e pesos são **cópia bit a bit** do catálogo já publicado e em uso.
>
> **Cutover permanece desativado, ponderação permanece vazia, os quatro rascunhos
> permanecem intactos** — por decisão expressa, não por omissão.

Data: 02/08/2026 · `main` `e964488` · **nenhuma alteração de código**

---

## 1. Decisões aprovadas

Resposta consolidada do responsável: `T: A ; M: A ; A-04: A ; A-02: A ; A-03: A`

| ID | Decisão | Efeito |
|---|---|---|
| **T** | Um tema global único, código `GERAL` | Satisfaz a obrigatoriedade estrutural sem arbitrar taxonomia |
| **M** | Somente Gestão Assistida | Auditoria Mensal fica desligada até haver critérios |
| **A-04** | Ponderação **não** publicada | Índice consolidado não é calculado; servidor não inventa |
| **A-02** | Cutover **desativado** | Auditoria Semanal segue integralmente operável |
| **A-03** | Rascunhos **como estão** | Único caminho que não fabrica dado nem cria funcionalidade |

### O que eu não perguntei, e por quê

Três coisas que pareciam decisão e não eram:

- **Metas, tolerâncias e pesos** já estavam publicados em `indicator_versions` e em uso pela
  Auditoria Semanal. Levá-los para a configuração regional **preserva o comportamento**; pedir
  que fossem redigitados seria criar risco de divergência sem criar informação.
- **A-01** (`target_band`) é **inerte**: 10 `higher_better` + 3 `lower_better`, zero `target_band`.
- **Os 40 códigos** e a **carga de dados** não são necessários à ativação. Não foram criados.

---

## 2. Matriz decisão → tabela → efeito → rollback

| Decisão | Tabela / campo | Efeito | Rollback |
|---|---|---|---|
| **T** | `themes` (1), `theme_versions` (1) | tema `GERAL` global publicado | inativar por `catalog_set_theme_lifecycle` |
| **M** | `indicator_regional_config_versions.include_in_assisted_management = true`, `.include_in_monthly_audit = false` | os 13 entram na Gestão Assistida; nenhum na Mensal | nova versão da configuração com as flags invertidas |
| **BACKFILL** | `indicator_regional_configs` (13), `indicator_regional_config_versions` (13) | catálogo legado ganha configuração operacional na região RPS | inativar as configurações; a Auditoria Semanal nunca dependeu delas |
| **A-04** | `region_weightings` | **nada escrito** | n/a |
| **A-02** | `system_settings.weekly_audit_cutover_date` | **nada escrito**, segue JSON null | n/a |
| **A-03** | `evaluations` | **nada escrito** | n/a |

> **Reverter é inativar, não apagar.** Os gatilhos de 0036/0037 impedem excluir versão
> publicada — de propósito. O modelo de catálogo foi desenhado para nunca reescrever
> histórico, e o rollback correto respeita isso.

---

## 3. Backup de pré-ativação

`E:\AACE_Backups\producao-pre-135-ativacao-20260802-2146` · **cópia espelho verificada** em
`C:\Users\Asus\Documents\AACE_Backups_espelho\producao-pre-135-ativacao-20260802-2146`

| | |
|---|---|
| Momento | depois de `0001–0051`, **antes** da primeira escrita da 12-B |
| Arquivos | **66** (65 JSON + `README_RESTORE.txt`), com `SHA256SUMS.txt` |
| Tabelas | **45** · **193 linhas** |
| Verificação | hash, tamanho, JSON válido e contagem **relidos do disco**, nas **duas** cópias |
| Backup anterior | `producao-pre-135-20260802-2013` reconferido: **continua íntegro** |

A diferença entre os dois backups é exatamente **1 linha** — a semente
`weekly_audit_cutover_date` criada pela 0047. Os dois são preservados: o primeiro reverte a
1.3.5 inteira, o segundo reverte apenas a ativação.

**PITR continua desabilitado e não há backup físico.** Estes exports são o único recurso.

> **Um defeito do meu verificador, corrigido:** ele fazia `JSON.parse` de todo arquivo do
> pacote e acusava `README_RESTORE.txt` como "JSON inválido". O backup estava certo; a
> checagem é que estava errada. Passou a parsear apenas os `.json`.

---

## 4. Simulação antes de gravar

O mesmo script calcula o plano nos dois modos, então **simulação e execução não podem
divergir**. A simulação devolveu:

```
JA CONFIGURADOS: 0   A CRIAR: 13      TEMA 'GERAL': sera criado
themes 0->1 · theme_versions 0->1 · configs 0->13 · versoes_config 0->13
region_weightings 0->0 · audit_criteria 0->0 · evaluations 4->4 · cutover null->null
```

**Guardas de sanidade no próprio script**, que abortam antes de qualquer escrita: se houver
mais de uma região (o plano aprovado cobre a região única) ou se os indicadores ativos
publicados não forem exatamente 13.

---

## 5. Execução

Tudo pelas RPCs canônicas (`catalog_create_theme`, `catalog_add_theme_version`,
`catalog_publish_theme_version`, `catalog_save_regional_config_draft`,
`catalog_publish_regional_config_version`), sob a conta do **proprietário**, que autorizou a
ativação — a trilha do catálogo registra `created_by`/`published_by` reais. **Nenhum SQL
manual contornou as regras.**

| Indicador | Meta | Tolerância | Peso | Ordem |
|---|---:|---:|---:|---:|
| IND-001 BL na Renovação | 30 | 10 | 5 | 1 |
| IND-002 Domínio de Portfólio | 85 | 10 | 4 | 2 |
| IND-003 Venda de SDs | 25 | 15 | 5 | 3 |
| IND-004 Venda de Avançadas | 100 | 15 | 5 | 4 |
| IND-005 Convergência | 35 | 10 | 5 | 5 |
| IND-006 Churn | 1 | 20 | 5 | 6 |
| IND-007 % Quebra | 10 | 15 | 5 | 7 |
| IND-008 Delta Ticket | 0 | 10 | 4 | 8 |
| IND-009 Renovação | 82 | 8 | 5 | 9 |
| IND-010 Aparelhos | 100 | 15 | 3 | 10 |
| IND-011 Gestão de Prospecção | 90 | 10 | 5 | 11 |
| IND-012 Gestão de Funil | 3 | 15 | 5 | 12 |
| IND-013 Taxa de FPD | 15 | 18 | 5 | 13 |

### Contagens antes → depois

| Tabela | Antes | Depois |
|---|---:|---:|
| `themes` · `theme_versions` | 0 · 0 | **1 · 1** |
| `indicator_regional_configs` | 0 | **13** |
| `indicator_regional_config_versions` | 0 | **13** |
| `region_weightings` | 0 | **0** |
| `audit_criteria` | 0 | **0** |
| `evaluations` · `evaluation_answers` | 4 · 48 | **4 · 48** |
| `official_snapshots` · `action_plans` | 0 · 1 | **0 · 1** |
| `assisted_cycles` | 0 | **0** |
| `weekly_audit_cutover_date` | null | **null** |

---

## 6. Provas

### A que mais importa — nada foi inventado

```
total 13 · identicos 13 · divergentes 0
```

Comparação campo a campo entre o que foi gravado na configuração regional e o que já estava
publicado em `indicator_versions`. **Treze de treze idênticos.**

### Integridade referencial

| | |
|---|---|
| Apontam para versão de indicador **publicada e vigente** | **13/13** |
| Apontam para versão de tema **publicada** | **13/13** |
| Configurações sem versão · versões órfãs · duplicadas | **0 · 0 · 0** |

### Idempotência

Reexecução em simulação depois da gravação:

```
JA CONFIGURADOS: 13   A CRIAR: 0   TEMA 'GERAL': ja existe
IDEMPOTENTE: nada a fazer. Uma nova execucao produziria ZERO alteracoes.
```

### A Auditoria Semanal continua operável

| | |
|---|---|
| `weeklyAuditClosed` | **false** |
| `weeklyAuditCutoverDate` | **null** |
| Itens do checklist semanal | **16**, intactos |
| Os 4 rascunhos | **intactos** — 2 `green`, 45 `not_evaluated`, 1 `not_applicable` |

### Escopo, RLS e autorização

| Prova | Resultado |
|---|---|
| GC enxerga as 13 configurações e o tema | ✅ |
| GC enxerga **1** operação · Admin enxerga **14** | ✅ |
| `anon` lê `indicator_regional_config_versions` / `theme_versions` | ✅ `42501 permission denied` |
| GC publica configuração regional | ✅ recusado |
| GC cria tema | ✅ `sem permissao para administrar o catalogo desta regiao` |
| RLS habilitada e **forçada** | **45/45** |
| `anon` com grant nas tabelas novas | **0** |
| Gatilhos desabilitados | **0** de 71 |

### Ponderação — o servidor não inventa

```
get_weighting_status() -> configured: false · "Ponderacao nao configurada"
```

### Gate técnico

| | |
|---|---|
| Suíte | **2.305 verdes em 136 arquivos** — sem regressão |
| `tsc --noEmit` | ✅ |
| `migration list` | **51/51, zero divergência** |
| Arquivos de código alterados | **nenhum** — logo, sem rebuild e sem mudança de bundle |

---

## 6-A. Uma região, três unidades — confirmado pelo responsável

Confirmação expressa em 02/08/2026: **não existem regiões separadas; tudo é a mesma região.**

| Unidade | Região | Parceiros |
|---|---|---|
| `PR CAPITAL` | `RPS` | 4 |
| `PR INTERIOR` | `RPS` | 6 |
| `SANTA CATARINA` | `RPS` | 4 |

**Paraná e Santa Catarina são nomes de UNIDADE, nunca de região.** Isso importa porque a
configuração operacional da 1.3.5 tem chave `(region_id, indicator_definition_id)` — é **por
região**. Logo, o único conjunto de 13 configurações publicado atende **as 14 operações**, no PR
e em SC igualmente. Configurar "por estado" criaria estrutura que o modelo não tem.

### O alcance de cada papel, medido em produção

| Papel | Operações | Configurações | Consultar ciclo |
|---|---:|---:|---|
| **Admin** | **14/14** | **13/13** | **global** |
| Regional | 14/14 | 13/13 | permitido |
| Coordenador | 4 | 13/13 | só na coordenadoria |
| Gerente de Canal | 2 | 13/13 | só nos seus parceiros |

> **SUPERSEDIDO em 22/08/2026 (migration 0054).** O proprietário decidiu que o Administrador é
> **superconjunto dos papéis**: ele abre, registra e fecha ciclo, e cria/responde/envia Auditoria
> Mensal em qualquer parceiro. O bloco vazio descrito abaixo passou a ser **preenchível pelo próprio
> admin**. O texto original é mantido como registro do estado em 02/08/2026 — ver
> [Matriz §13](AAPEX-135-MATRIZ-DE-PERMISSOES.md) e
> [Decisões §12](../business/AAPEX-135-DECISOES-EMPRESARIAIS.md).
>
> *(Texto de 02/08/2026)* **O Administrador vê tudo, mas não lança nada na Gestão Assistida.**
> `app.is_assisted_operator` exige papel `channel_manager` **e** vínculo com a operação;
> `app.is_admin()` **deliberadamente não é atalho**, e isso é testado. Abrir, registrar e fechar
> ciclo é exclusivo do GC responsável — leitura por `app.has_operation_access`, execução por
> `app.is_assisted_operator`. Está na Matriz de Permissões §3.
>
> **Consequência que gera falso defeito:** um admin que abra a ficha de um parceiro vê o bloco
> da Gestão Assistida **vazio enquanto nenhum GC tiver aberto o primeiro ciclo**. Não é falha de
> escopo nem de backfill. Fazer o admin lançar seria a regra de negócio da nota ¹ da matriz —
> *"ainda não declarada, não presumir"* — e portanto **mudança funcional**, fora da 12-B.

---

## 7. O primeiro ciclo real — NÃO é gate de release

**Decisão do responsável, 03/08/2026:** a conferência humana com um Gerente de Canal **deixa de
ser pendência bloqueante**. O primeiro ciclo real da Gestão Assistida será aberto
**naturalmente quando o aplicativo entrar em uso**, e não constitui gate de release.

**Nada foi alterado para chegar a isso.** Nenhuma permissão, papel, conta, política de RLS ou
fluxo operacional foi tocado. É reclassificação de escopo, não mudança de sistema.

### O que está provado, e em que camada

| Camada | Prova | Onde |
|---|---|---|
| Regra de projeção, cálculo, status e fechamento | ✅ **2.329 testes** contra PGlite, com as **mesmas 52 migrations** | suíte |
| Abertura de ciclo, idempotência concorrente, `SEM DADO` ≠ zero, imutabilidade | ✅ exercitado ponta a ponta | suíte + Fase 11 |
| `open_assisted_cycle` funcionando **depois** do cutover e do expurgo | ✅ caso dedicado | `legacy_purge.integration.test.ts` |
| Autorização e alcance dos quatro papéis, **em produção** | ✅ por impersonação, com as contas reais | Fase 12-B §6-A |
| Configuração visível ao GC, **em produção** | ✅ **13/13** com as claims de um GC real | Fase 12-B §6-A |
| `anon` recusado nas tabelas e RPCs novas | ✅ `42501` em todas | Fase 12 e 12-B |
| GC recusado ao publicar catálogo ou criar tema | ✅ recusas por papel | Fase 12-B §6-A |

**O que continua sem ter acontecido, e é dito sem eufemismo:** `assisted_cycles = 0`. **Nenhum
ciclo real foi aberto em produção pela interface.** Não se afirma aqui que esse caminho foi
testado em produção — ele não foi.

**Por que isso não bloqueia a release.** O que faltava era o *round-trip de interface* sobre um
caminho cuja **lógica** está provada contra o mesmo esquema e cuja **autorização** está provada
contra o banco real. As duas formas de forçar o teste eram piores que a lacuna: redefinir senha
de um gerente real, ou injetar conta sintética em base de produção. O responsável recusou as
duas, e decidiu que o uso real é o exercício adequado.

> **Diferença em relação à dívida do leitor de tela.** Aquela continua **aberta**: é uma
> verificação que ninguém fez e que nenhum uso normal produz sozinho. Esta se resolve na
> primeira semana de operação, por definição — e o app já recusa tudo que não deve permitir.

---

## 8. Pendências reais remanescentes

| Pendência | Estado | O que falta |
|---|---|---|
| **Critérios da Auditoria Mensal** | 0 em produção | definição empresarial dos critérios por indicador/região |
| **M = B** (ligar a Mensal) | bloqueada | depende dos critérios acima |
| **A-04** (pesos) | não configurada, por decisão | os dois pesos, quando fizer sentido medir os dois eixos |
| **A-02** (cutover) | desativado, por decisão | confiança operacional na Gestão Assistida com dado real |
| **A-03** (rascunhos) | em rascunho, por decisão | migration nova, se um dia se quiser cancelar/arquivar formalmente |
| **A-07** | aberta | sem mudança |
| **Gate 17 · Etapa B** | devido | leitor de tela, dívida conhecida da 1.3.5 |
| **Os 40 códigos** | não tratados | exigiriam o staging congelado |
| ~~1º ciclo real pela interface~~ | ~~devido~~ | **NÃO É GATE** — decisão de 03/08/2026, ver §7 |

**A ordem obrigatória foi respeitada:** `BACKFILL → A-04 → A-02 → A-03`. O backfill foi
executado; as três seguintes foram decididas como *não ativar*, o que é uma decisão tomada, e
não uma etapa pulada.

---

## 9. Smoke humano

**Caminho A — Administrador**, escolhido pelo responsável. Confirmado em 02/08/2026:

| # | Ponto | Resultado |
|---|---|---|
| 1 | Login | ✅ |
| 2 | **VERSÃO 1.3.5** | ✅ |
| 3 | Dashboard carrega | ✅ |
| 4 | As **14 operações** das três unidades | ✅ |
| 5 | As **13 configurações** | ✅ |

**Confirmação do proprietário:** *"caminho A, admin, tudo feito e ok"*.

Registrado com a redação literal que ele usou — não a frase-modelo `SMOKE ATIVAÇÃO APROVADO`.
Ele já havia instruído, na mensagem anterior, a concluir a fase depois deste smoke.

**A ausência de ciclo preenchido foi antecipada e aceita** como esperada, por `assisted_cycles = 0`
e porque o Administrador não é quem abre ciclo. Ver §6-A e §7.

---

## 10. Estado final

| | |
|---|---|
| Produção `plnbgdabciwygsmnyddy` | `0001–0051`, Local = Remote **51/51** |
| Catálogo ativado | tema `GERAL` + **13 configurações** publicadas na região `RPS` |
| Cobertura | as **14 operações**, nas três unidades |
| Gestão Assistida | **ATIVA** |
| Auditoria Mensal | **DESLIGADA** — `audit_criteria = 0` |
| Cutover | **DESATIVADO** — `weekly_audit_cutover_date` JSON null |
| Ponderação | **VAZIA** — `region_weightings = 0` |
| Os quatro rascunhos de 29/07 | **INTACTOS** — 4, ainda `draft`, respostas inalteradas |
| Auditoria Semanal | **operável, e agora provado em uso real** — ver §11 |
| Homologação `qjvpkaurihjvzktlinhp` | **sem nenhuma escrita**; CLI religada a ela ao final |
| Staging `qcixfsdyfpankpatbays` | **INTOCADO** |
| Backups | `producao-pre-135-20260802-2013` e `producao-pre-135-ativacao-20260802-2146` (+ espelho) |
| Credenciais | **nenhuma criada, lida, redefinida ou armazenada** |
| Fase 13 | **não iniciada** |

---

## 11. Um fato novo durante o smoke, e ele prova mais do que a minha checagem

Às **01:55 UTC de 03/08/2026** (22:55 local), durante o smoke do Administrador, o aplicativo
**criou uma nova Auditoria Semanal** ao abrir a ficha de um parceiro:

| | |
|---|---|
| Evento na trilha | `evaluation.created` · `evaluation` · **success** |
| Ator | conta de **administrador** |
| Registro | `Semana de 03/08/2026`, `weekly`, `legacy_template`, **`draft`** |
| Respostas | **+16** `not_evaluated` (48 → 64) |
| `audit_logs` | **0 → 1** — o **primeiro evento de trilha que a produção já teve** |
| `evaluations` | **4 → 5** |

**Não é defeito, e não é efeito do backfill.** É o fluxo legado da Auditoria Semanal fazendo o
que sempre fez: com `weekly_audit_cutover_date` nulo, `start_evaluation` abre o ciclo semanal
para quem tem acesso à operação. A guarda de cutover da 0047 é **inerte** enquanto a data for
nula, e ela é nula por decisão (A-02 = A).

**O que isso melhora no registro:** a minha prova de que "a Auditoria Semanal continua operável"
era de leitura (`weeklyAuditClosed: false`). Esta é **de uso real, em produção, depois do
backfill** — mais forte. O backfill não interferiu no caminho legado, como o contrato exigia.

**Os quatro rascunhos originais permanecem intactos**, conforme A-03: seguem 4, ainda em
`draft`, e as respostas deles não mudaram — as 2 `green` e a 1 `not_applicable` continuam lá.
As 61 `not_evaluated` são as 45 originais mais as 16 do registro novo.

> **Diferença de permissão que vale registrar:** no fluxo **legado**, `start_evaluation` exige
> apenas `app.has_operation_access` — por isso um administrador consegue abrir Auditoria
> Semanal. Na **Gestão Assistida**, `app.is_assisted_operator` exige `channel_manager` com
> vínculo, e o administrador **não** consegue abrir ciclo. Os dois modelos convivem de
> propósito, e confundi-los gera falso diagnóstico.

---

## 12. Segunda rodada — o modelo legado sai de operação

> **O §11 anterior chamava a criação da quinta Auditoria Semanal de "prova positiva". O
> proprietário rejeitou essa leitura, e estava certo: uma consulta que grava é defeito, não
> evidência.** Esta seção corrige o registro e documenta o que foi feito a respeito.

### A apuração

| Camada | Onde |
|---|---|
| Tela | `OperationDetailScreen` (ficha do Parceiro) |
| Ação | botão **"Checklist semanal legado"**, `onPress={() => void launch('weekly')}` |
| Cadeia | `launch()` → `EvaluationsProvider.startEvaluation` → `SupabaseEvaluationsRepository.startEvaluation` → RPC `public.start_evaluation` |

**Duas conclusões, e uma desmente o diagnóstico inicial:**

1. **Navegar e consultar NÃO gravava.** Os dois `useEffect` da ficha chamam apenas
   `getOperationPeople` e `listAudits`, ambos de leitura. Abrir a ficha nunca criou nada.
2. **O botão criava na hora, sem confirmação** — e o rótulo "Checklist semanal legado"
   parecia navegação. Esse era o defeito de desenho.

**Sobre a autorização:** `start_evaluation` sempre exigiu apenas `app.has_operation_access`,
desde as migrations `0006`/`0031` — o administrador **estava autorizado pelo sistema**. Mas a
**Matriz de Permissões nunca teve seção para o modelo legado**; a linha "consultar global" que
se citou era da Gestão Assistida. Era lacuna documental, não violação. Fechada agora na
[Matriz §12](AAPEX-135-MATRIZ-DE-PERMISSOES.md).

**Sobre proliferação:** `start_evaluation` é idempotente por `(operação, frequência, rascunho)`
— clicar de novo no mesmo parceiro reaproveitava. Outro parceiro criaria outro. A idempotência
é por **status**, não por período (achado O-06, já conhecido).

### O que foi feito — migration 0052

**Estrutural. Não apaga nada por si.**

- a guarda de cutover passa a valer para as **duas** frequências, não só `weekly`;
- a **cláusula de escape** para rascunho existente foi **removida** — a exigência agora é
  impedir *qualquer* abertura nova, e os rascunhos deixaram de existir;
- a chave `weekly_audit_cutover_date` é **preservada**, com o nome declarado histórico e a
  linhagem **A-02** mantida na descrição;
- nova RPC **`admin_purge_legacy_evaluations`**: só administrador, motivo obrigatório, e
  **recusa** se houver avaliação fora de rascunho, snapshot, validação, diagnóstico, evidência
  ou plano vinculado.

**A interface:** os dois botões e a função `launch` saíram. O histórico legado continua
visível e somente leitura. **A interface nunca foi a guarda** — quem recusa é o servidor.

### Backup e prova antes de apagar

`E:\AACE_Backups\producao-pre-expurgo-legado-20260802-2334` (+ espelho em `C:`) — **67
arquivos, 45 tabelas, 239 linhas**, verificados relendo do disco nas duas cópias.

`INVENTARIO-PRE-EXPURGO.json` guarda as **5 avaliações**, as **64 respostas** e a **trilha**
integrais, com SHA-256 por registro e por conjunto:

```
avaliacoes  FF335291B2900EBF14D6E853F9BF96CD1B851F1A735704F809D67C27DF5D0356
respostas   083873E204AE0E0F4DB84AF7BB081E83223CBC41D313DD9AF5E92D954BE5E969
trilha      E4A81E6DEFC89DAAD78880D0B3A9EC5384C6F7B1A9A6A571B1C28C3EB412239A
```

**Prova de que nada concluído se perde**, medida antes:

```
fora de rascunho 0 · snapshots 0 · validacoes 0 · diagnosticos 0
evidencias 0 · vinculos de evidencia 0 · planos vinculados 0 · Storage 0
```

**Nenhuma auditoria legada jamais foi concluída nesta produção.**

### Validação em homologação, antes de produção

0052 aplicada lá primeiro. E o melhor resultado foi uma **recusa**: o expurgo foi negado
porque a homologação tem **2 avaliações aprovadas, 2 snapshots, 2 evidências e 1 plano
vinculado**. A guarda foi provada contra histórico real, e a fixture da Fase 11 ficou intacta.

### Execução em produção

| Ordem | Ato | Resultado |
|---|---|---|
| 1 | migration 0052 | **52/52**, zero divergência |
| 2 | cutover | **2026-08-02**, fuso `America/Sao_Paulo`, `weeklyAuditClosed: true` |
| 3 | expurgo | **5 avaliações · 64 respostas** |

Fechar a porta **antes** de limpar, para que nada pudesse nascer no intervalo.

### Validação

| Exigência | Resultado |
|---|---|
| `evaluations = 0` | ✅ |
| `evaluation_answers = 0` | ✅ |
| snapshots oficiais = 0 | ✅ |
| nenhum botão legado visível | ✅ **0 ocorrências** no bundle servido |
| abrir novo legado é recusado | ✅ **4/4** — admin e GC, semanal e mensal |
| Gestão Assistida disponível | ✅ leitura permitida ao GC |
| Auditoria Mensal ainda desligada | ✅ `audit_criteria = 0` |
| produção sem erro | ✅ |
| backup e rollback preservados | ✅ dois backups + inventário + runbook |

**A trilha não foi apagada.** `audit_logs.object_id` é `text` sem FK, então o evento do smoke
sobreviveu. A produção terminou com **três** eventos:

```
evaluation.created         02/08 22:55  — PRESERVADO, do smoke que originou tudo
weekly_audit_cutover_set   02/08 23:43
legacy_evaluations_purged  02/08 23:44  — motivo, 5 apagadas, 64 respostas, ids, fuso, ator
```

**Preservado, como exigido:** tabelas, catálogo legado (1 modelo, 1 versão, **24 itens**),
migrations, 13 configurações regionais, 14 operações, 17 usuários, o plano de ação legado, as
medições e os resultados de indicador. **Nenhuma remoção física. Nenhuma reestruturação.**

### Smoke final — o teste que faltou da primeira vez

Consulta apenas, pelo Administrador: versão 1.3.5, dashboard, ausência dos botões, histórico
presente, Gestão Assistida e Auditoria Mensal alcançáveis.

**Confirmação do proprietário:** *"smoke ativação feito e aprovado"* (03/08/2026).

**E as contagens foram reconferidas depois da navegação:**

```
ANTES  evaluations 0 · answers 0 · snapshots 0 · trilha 3 · ciclos 0 · planos 1
DEPOIS evaluations 0 · answers 0 · snapshots 0 · trilha 3 · ciclos 0 · planos 1
```

**Idênticas, e a trilha com os mesmos três eventos.** Navegar não grava. O defeito de 02/08
está fechado por medição, não por promessa.

### Testes

`legacy_purge.integration.test.ts` (13 casos) e `legacyCheckoutRemoved.test.ts` (11 casos).
Suíte: **2.329 verdes em 138 arquivos** (eram 2.305 em 136).

> **Três casos de `weekly_audit_cutover` foram reescritos e um de terminologia atualizado.**
> Eles codificavam o contrato antigo — escape para rascunho, `monthly` nunca afetado, botão
> obrigatório. A decisão mudou, então o teste que a encodava mudou junto, **com a razão escrita
> no próprio arquivo**. Nenhuma asserção foi apagada em silêncio.

---

## 13. Encerramento definitivo

**A Fase 12-B está ENCERRADA em 03/08/2026**, sem pendência bloqueante.

### O que a fase entregou

1. **Decisões empresariais tomadas e registradas** — `T`, `M`, `A-04`, `A-02`, `A-03`, mais a
   segunda rodada (opção 4). A-02 e A-03 foram **decididas duas vezes no mesmo dia**, e as duas
   versões estão no registro, porque a virada teve causa e a causa importa.
2. **Backfill executado e idempotente** — tema `GERAL` + 13 configurações regionais, com valores
   **13/13 idênticos** ao catálogo vigente. Nenhum valor empresarial arbitrado.
3. **Modelo legado encerrado** — migration `0052`, cutover nas duas frequências, botões
   removidos, 5 avaliações e 64 respostas expurgadas com inventário e trilha preservada.
4. **Um defeito real encontrado, apurado e corrigido** — o botão que gravava sem confirmação,
   achado pelo próprio smoke.
5. **Uma lacuna documental fechada** — a Matriz de Permissões nunca declarara o modelo legado.

### Estado em que a produção fica

```
plnbgdabciwygsmnyddy   migrations 0001-0052, Local = Remote 52/52
                       cutover 2026-08-02 ATIVO (America/Sao_Paulo)
                       evaluations 0 · evaluation_answers 0 · official_snapshots 0
                       assisted_cycles 0 · action_plans 1 · audit_logs 3
                       tema GERAL + 13 configuracoes regionais publicadas
                       region_weightings 0 · audit_criteria 0
```

**Gestão Assistida ativa e único caminho semanal. Auditoria Mensal desligada.**

### O que continua aberto, e nenhum deles bloqueia

| Pendência | Natureza |
|---|---|
| **Critérios da Auditoria Mensal** | decisão empresarial — é o que impede ligar a Mensal |
| **A-04** (pesos) | decisão empresarial; sem efeito visível enquanto a Mensal estiver desligada |
| **A-07** (autoridade regional) | decisão empresarial, sem mudança |
| **Gate 17 · Etapa B** (leitor de tela) | **dívida técnica real e aberta** da 1.3.5 |
| **Os 40 códigos** | exigiriam o staging congelado, proibido |
| **Quem pode iniciar o legado**, se reaberto | nunca decidido, só herdado do código |

**A Fase 13 não foi iniciada.**

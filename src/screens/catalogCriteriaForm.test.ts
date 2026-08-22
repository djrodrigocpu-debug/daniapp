/**
 * PROVA ESTÁTICA — lacuna L-1 do laboratório de simulação (03/08/2026):
 * "não existe UI administrativa para definir critérios mensais".
 *
 * A frase era PARCIALMENTE imprecisa — a tela coletava código e pergunta e
 * publicava — mas o que faltava era real: dos dez campos de D4, sete ficavam
 * nos defaults do servidor sem o operador ver, não havia "nova versão" (única
 * forma de alterar critério publicado, já que excluir é recusado por gatilho),
 * não havia "inativar/reativar" e o cartão da configuração se chamava apenas
 * "Indicador". Fechado em 22/08/2026.
 *
 * FRONTEIRA ASSUMIDA: nenhuma tela é montada. Como `accessibilityAudit.test.ts`
 * e `performancePlanLink.test.ts`, isto prova que o código foi ESCRITO — que os
 * campos existem com rótulo acessível e que os repositórios são chamados — e
 * não que um humano preencheu o formulário. O exercício pela interface continua
 * sendo gate humano, e a ressalva L-1 só pode ser declarada superada depois dele.
 */
import { describe, it, expect } from 'vitest';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

const RAIZ = join(__dirname, '..', '..');
const ler = (caminho: string) => readFileSync(join(RAIZ, caminho), 'utf8');

const tela = ler('src/screens/admin/CatalogSection.tsx');
const repo = ler('src/data/repositories/CatalogRepository.ts');

describe('formulário de critério de processo (CatalogSection › ConfigCard)', () => {
  it('coleta os campos de D4 que o operador decide, cada um com rótulo acessível', () => {
    for (const rotulo of [
      'Código do critério',
      'Pergunta do critério',
      'Descrição do critério',
      'Orientação do critério',
      'Ordem do critério',
      'Critério obrigatório',
      'Evidência obrigatória',
      'Permite não aplicável',
      'Exige justificativa no não aplicável',
    ]) {
      expect(tela, rotulo).toContain(`accessibilityLabel="${rotulo}"`);
    }
  });

  it('envia os parâmetros ao repositório, e não só a pergunta', () => {
    for (const campo of [
      'description', 'guidance', 'sortOrder', 'required', 'evidenceRequired', 'allowsNa', 'requiresJustification',
    ]) {
      expect(tela, campo).toMatch(new RegExp(`\\b${campo}\\b`));
    }
    expect(tela).toMatch(/catalog\.createCriterion\(config\.id, code \?\? '', input\)/);
  });

  it('oferece nova versão e inativar/reativar — as duas ações que faltavam', () => {
    expect(tela).toMatch(/catalog\.addCriterionVersion\(cr\.id, input\)/);
    expect(tela).toMatch(/catalog\.setCriterionLifecycle\(cr\.id, 'inactive'\)/);
    expect(tela).toMatch(/catalog\.setCriterionLifecycle\(cr\.id, 'active'\)/);
    expect(tela).toContain("title=\"Inativar\"");
    expect(tela).toContain("title=\"Reativar\"");
  });

  it('diz ao operador o que cada versão exige, em texto e não só em cor', () => {
    expect(tela).toContain('describeCriterionFlags(v)');
    expect(tela).toMatch(/<LifecycleBadge lifecycle=\{cr\.lifecycle\} \/>/);
  });

  it('a justificativa só é gravada quando o critério permite N/A (portão inexistente não é prometido)', () => {
    expect(tela).toContain('requiresJustification: allowsNa && requiresJustification');
  });
});

describe('o cartão da configuração identifica o indicador', () => {
  it('a leitura direta traz o código pelo embed da definição', () => {
    expect(repo).toContain("'indicator_definitions(code), '");
    expect(repo).toMatch(/indicatorCodeFromEmbed\(raw\.indicator_definitions\)/);
  });
});

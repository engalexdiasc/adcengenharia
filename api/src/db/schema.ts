import { sql } from 'drizzle-orm';
import { sqliteTable, integer, text, real, uniqueIndex, index } from 'drizzle-orm/sqlite-core';

// ---------------------------------------------------------------------------
// Convenções
//   *Centavos -> valores monetários em centavos (R$ 1.234,56 = 123456)
//   *Bp       -> percentuais em centésimos de ponto (11,20% = 1120)
// ---------------------------------------------------------------------------

export const ANEXOS = ['I', 'II', 'III', 'IV', 'V'] as const;
export const REGRAS_CNAE = ['normal', 'fator_r', 'transporte_icms'] as const;
export const TRIBUTOS = ['IRPJ', 'CSLL', 'COFINS', 'PIS', 'CBS', 'IBS', 'CPP', 'ISS', 'ICMS', 'IPI'] as const;
export const STATUS_PROPOSTA = ['rascunho', 'enviada', 'aceita', 'recusada', 'cancelada'] as const;
export const TIPOS_PESSOA = ['PF', 'PJ'] as const;

const criadoEm = () => text('criado_em').notNull().default(sql`(CURRENT_TIMESTAMP)`);
const atualizadoEm = () => text('atualizado_em').notNull().default(sql`(CURRENT_TIMESTAMP)`);

// ===========================================================================
// Configuração
// ===========================================================================

/** Dados da ADC usados no cabeçalho, rodapé e assinatura (linha única, id = 1) */
export const empresa = sqliteTable('empresa', {
  id: integer('id').primaryKey(),
  razaoSocial: text('razao_social').notNull(),
  nomeFantasia: text('nome_fantasia'),
  cnpj: text('cnpj').notNull(),
  inscricaoEstadual: text('inscricao_estadual'),
  inscricaoMunicipal: text('inscricao_municipal'),
  logradouro: text('logradouro'),
  numero: text('numero'),
  bairro: text('bairro'),
  cidade: text('cidade'),
  uf: text('uf'),
  cep: text('cep'),
  telefone: text('telefone'),
  email: text('email'),
  rodape: text('rodape'), // linha de serviços do rodapé
  atualizadoEm: atualizadoEm(),
});

/** Parâmetros fiscais e valores padrão das propostas (linha única, id = 1) */
export const parametros = sqliteTable('parametros', {
  id: integer('id').primaryKey(),
  // Simples Nacional, atualizados mensalmente com a contadora
  rbt12Centavos: integer('rbt12_centavos').notNull().default(0), // receita bruta 12 meses
  folha12Centavos: integer('folha12_centavos').notNull().default(0), // folha + pró-labore 12 meses (Fator R)
  competencia: text('competencia'), // AAAA-MM a que os valores se referem
  // Formação de preço padrão
  despesasPadraoBp: integer('despesas_padrao_bp').notNull().default(0),
  margemPadraoBp: integer('margem_padrao_bp').notNull().default(0),
  // Textos padrão da proposta
  validadePadraoDias: integer('validade_padrao_dias').notNull().default(10),
  condicaoPagamentoPadrao: text('condicao_pagamento_padrao'),
  prazoExecucaoPadrao: text('prazo_execucao_padrao'),
  localExecucaoPadrao: text('local_execucao_padrao'),
  freteCondicaoPadrao: text('frete_condicao_padrao'),
  garantiaPadrao: text('garantia_padrao'),
  observacoesPadrao: text('observacoes_padrao'),
  atualizadoEm: atualizadoEm(),
});

/** Controle da numeração NNNN/AAAA, reiniciando a cada ano */
export const sequenciaPropostas = sqliteTable('sequencia_propostas', {
  ano: integer('ano').primaryKey(),
  ultimoNumero: integer('ultimo_numero').notNull().default(0),
});

// ===========================================================================
// Simples Nacional
// ===========================================================================

/** Atividades da ADC e como cada uma é tributada */
export const cnae = sqliteTable('cnae', {
  id: integer('id').primaryKey({ autoIncrement: true }),
  codigo: text('codigo').notNull().unique(), // ex.: 71.12-0-00
  descricao: text('descricao').notNull(),
  anexo: text('anexo', { enum: ANEXOS }).notNull(), // anexo base (para fator_r: o anexo V)
  regra: text('regra', { enum: REGRAS_CNAE }).notNull().default('normal'),
  icmsSt: integer('icms_st', { mode: 'boolean' }).notNull().default(false), // retira a parcela do ICMS
  ativo: integer('ativo', { mode: 'boolean' }).notNull().default(true),
});

/** Faixas de receita de cada anexo, por período de vigência */
export const faixasSimples = sqliteTable(
  'faixas_simples',
  {
    id: integer('id').primaryKey({ autoIncrement: true }),
    anexo: text('anexo', { enum: ANEXOS }).notNull(),
    faixa: integer('faixa').notNull(), // 1 a 6
    receitaAteCentavos: integer('receita_ate_centavos').notNull(),
    aliquotaNominalBp: integer('aliquota_nominal_bp').notNull(),
    parcelaDeduzirCentavos: integer('parcela_deduzir_centavos').notNull(),
    vigenciaInicio: integer('vigencia_inicio').notNull(), // ano
    vigenciaFim: integer('vigencia_fim'), // ano; null = sem prazo
  },
  (t) => [uniqueIndex('ux_faixas').on(t.anexo, t.faixa, t.vigenciaInicio)],
);

/** Quanto de cada tributo compõe a alíquota do DAS, por anexo, faixa e vigência */
export const reparticaoSimples = sqliteTable(
  'reparticao_simples',
  {
    id: integer('id').primaryKey({ autoIncrement: true }),
    anexo: text('anexo', { enum: ANEXOS }).notNull(),
    faixa: integer('faixa').notNull(),
    tributo: text('tributo', { enum: TRIBUTOS }).notNull(),
    percentualBp: integer('percentual_bp').notNull(), // 33,50% do DAS = 3350
    vigenciaInicio: integer('vigencia_inicio').notNull(),
    vigenciaFim: integer('vigencia_fim'),
  },
  (t) => [uniqueIndex('ux_reparticao').on(t.anexo, t.faixa, t.tributo, t.vigenciaInicio)],
);

// ===========================================================================
// Cadastros
// ===========================================================================

export const clientes = sqliteTable('clientes', {
  id: integer('id').primaryKey({ autoIncrement: true }),
  tipoPessoa: text('tipo_pessoa', { enum: TIPOS_PESSOA }).notNull().default('PJ'),
  razaoSocial: text('razao_social').notNull(), // ou nome, se PF
  nomeFantasia: text('nome_fantasia'),
  cpfCnpj: text('cpf_cnpj').unique(), // somente números
  ieRg: text('ie_rg'),
  contatoNome: text('contato_nome'), // A/C padrão
  telefone: text('telefone'),
  email: text('email'),
  observacoes: text('observacoes'),
  ativo: integer('ativo', { mode: 'boolean' }).notNull().default(true),
  criadoEm: criadoEm(),
  atualizadoEm: atualizadoEm(),
});

export const enderecos = sqliteTable(
  'enderecos',
  {
    id: integer('id').primaryKey({ autoIncrement: true }),
    clienteId: integer('cliente_id')
      .notNull()
      .references(() => clientes.id, { onDelete: 'cascade' }),
    descricao: text('descricao'), // ex.: Sede, Obra Fazenda X
    logradouro: text('logradouro').notNull(),
    numero: text('numero'),
    complemento: text('complemento'),
    bairro: text('bairro'),
    cidade: text('cidade').notNull(),
    uf: text('uf').notNull(),
    cep: text('cep'),
    principal: integer('principal', { mode: 'boolean' }).notNull().default(false),
  },
  (t) => [index('ix_enderecos_cliente').on(t.clienteId)],
);

// ===========================================================================
// Propostas
// ===========================================================================

/** Cópia dos dados do cliente no momento da emissão */
export type ClienteSnapshot = {
  razaoSocial: string;
  nomeFantasia?: string | null;
  cpfCnpj?: string | null;
  ieRg?: string | null;
  endereco?: string | null; // já formatado: Rua, nº - Bairro - Cidade/UF - CEP
  email?: string | null;
};

export const propostas = sqliteTable(
  'propostas',
  {
    id: integer('id').primaryKey({ autoIncrement: true }),
    numero: text('numero').notNull().unique(), // 0001/2026
    ano: integer('ano').notNull(),
    sequencial: integer('sequencial').notNull(),
    status: text('status', { enum: STATUS_PROPOSTA }).notNull().default('rascunho'),
    dataEmissao: text('data_emissao').notNull(), // AAAA-MM-DD
    validadeDias: integer('validade_dias').notNull(),

    // Cliente
    clienteId: integer('cliente_id')
      .notNull()
      .references(() => clientes.id),
    enderecoId: integer('endereco_id').references(() => enderecos.id),
    clienteSnapshot: text('cliente_snapshot', { mode: 'json' }).$type<ClienteSnapshot>(),
    acNome: text('ac_nome'),
    acTelefone: text('ac_telefone'),

    // Formação de preço (interno)
    despesasBp: integer('despesas_bp').notNull().default(0),
    margemBp: integer('margem_bp').notNull().default(0),

    // Totais (aparecem no PDF)
    subtotalCentavos: integer('subtotal_centavos').notNull().default(0),
    descontoBp: integer('desconto_bp').notNull().default(0),
    descontoCentavos: integer('desconto_centavos').notNull().default(0),
    freteCentavos: integer('frete_centavos').notNull().default(0),
    freteCnaeId: integer('frete_cnae_id').references(() => cnae.id), // null = repasse, sem imposto
    totalCentavos: integer('total_centavos').notNull().default(0),

    // Indicadores internos (não aparecem no PDF)
    custoTotalCentavos: integer('custo_total_centavos').notNull().default(0),
    impostosCentavos: integer('impostos_centavos').notNull().default(0),
    lucroEstimadoCentavos: integer('lucro_estimado_centavos').notNull().default(0),

    // Condições comerciais
    condicaoPagamento: text('condicao_pagamento'),
    prazoExecucao: text('prazo_execucao'),
    localExecucao: text('local_execucao'),
    freteCondicao: text('frete_condicao'),
    garantia: text('garantia'),
    observacoes: text('observacoes'),

    // Acompanhamento
    dataEnvio: text('data_envio'),
    dataAceite: text('data_aceite'),
    aceiteNome: text('aceite_nome'),

    criadoEm: criadoEm(),
    atualizadoEm: atualizadoEm(),
  },
  (t) => [
    uniqueIndex('ux_propostas_ano_seq').on(t.ano, t.sequencial),
    index('ix_propostas_cliente').on(t.clienteId),
    index('ix_propostas_status').on(t.status),
    index('ix_propostas_data').on(t.dataEmissao),
  ],
);

export const itensProposta = sqliteTable(
  'itens_proposta',
  {
    id: integer('id').primaryKey({ autoIncrement: true }),
    propostaId: integer('proposta_id')
      .notNull()
      .references(() => propostas.id, { onDelete: 'cascade' }),
    ordem: integer('ordem').notNull(), // 001, 002...
    cnaeId: integer('cnae_id')
      .notNull()
      .references(() => cnae.id),
    descricao: text('descricao').notNull(),
    unidade: text('unidade').notNull().default('UN'),
    quantidade: real('quantidade').notNull().default(1),
    custoUnitarioCentavos: integer('custo_unitario_centavos').notNull().default(0),
    valorUnitarioCentavos: integer('valor_unitario_centavos').notNull(),
    valorTotalCentavos: integer('valor_total_centavos').notNull(),
    precoManual: integer('preco_manual', { mode: 'boolean' }).notNull().default(false),
  },
  (t) => [index('ix_itens_proposta').on(t.propostaId)],
);

/** "Foto" do cálculo do imposto por atividade, no momento da emissão */
export const impostosProposta = sqliteTable(
  'impostos_proposta',
  {
    id: integer('id').primaryKey({ autoIncrement: true }),
    propostaId: integer('proposta_id')
      .notNull()
      .references(() => propostas.id, { onDelete: 'cascade' }),
    cnaeId: integer('cnae_id').references(() => cnae.id),
    cnaeCodigo: text('cnae_codigo').notNull(),
    regra: text('regra', { enum: REGRAS_CNAE }).notNull(),
    anexoAplicado: text('anexo_aplicado', { enum: ANEXOS }).notNull(),
    faixa: integer('faixa').notNull(),
    rbt12Centavos: integer('rbt12_centavos').notNull(),
    fatorRBp: integer('fator_r_bp'),
    aliquotaNominalBp: integer('aliquota_nominal_bp').notNull(),
    parcelaDeduzirCentavos: integer('parcela_deduzir_centavos').notNull(),
    aliquotaEfetiva: real('aliquota_efetiva').notNull(), // % antes dos ajustes
    ajustes: text('ajustes'), // ex.: "-ISS +ICMS (Anexo I)", "-ICMS (ST)"
    aliquotaFinal: real('aliquota_final').notNull(), // % aplicada
    receitaCentavos: integer('receita_centavos').notNull(), // receita da atividade após desconto
    valorCentavos: integer('valor_centavos').notNull(),
  },
  (t) => [index('ix_impostos_proposta').on(t.propostaId)],
);

// ===========================================================================
// Tipos (equivalentes às classes de entidade no C#)
// ===========================================================================

export type Empresa = typeof empresa.$inferSelect;
export type Parametros = typeof parametros.$inferSelect;
export type Cnae = typeof cnae.$inferSelect;
export type FaixaSimples = typeof faixasSimples.$inferSelect;
export type ReparticaoSimples = typeof reparticaoSimples.$inferSelect;
export type Cliente = typeof clientes.$inferSelect;
export type NovoCliente = typeof clientes.$inferInsert;
export type Endereco = typeof enderecos.$inferSelect;
export type NovoEndereco = typeof enderecos.$inferInsert;
export type Proposta = typeof propostas.$inferSelect;
export type NovaProposta = typeof propostas.$inferInsert;
export type ItemProposta = typeof itensProposta.$inferSelect;
export type NovoItemProposta = typeof itensProposta.$inferInsert;
export type ImpostoProposta = typeof impostosProposta.$inferSelect;
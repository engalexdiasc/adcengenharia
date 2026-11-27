# ADC Propostas — Documento do Projeto

App web instalável no iPhone para cadastrar clientes, gerar propostas comerciais em PDF
(com logo e cálculo de impostos do Simples Nacional) e manter histórico consultável.

## Stack
| Camada        | Tecnologia                                  |
|---------------|---------------------------------------------|
| Frontend      | Angular + TypeScript + PWA (@angular/pwa)   |
| API           | Cloudflare Worker + Hono (TypeScript)       |
| Banco         | Cloudflare D1 (SQLite) + Drizzle ORM        |
| Hospedagem    | Cloudflare Pages                            |
| Acesso        | Cloudflare Access (login por e-mail)        |
| PDF           | pdf-lib (modelo com logo como base)         |

## Estrutura de pastas (planejada)
```
APP/
├── PROJETO.md        ← este documento
├── web/              ← frontend Angular
└── api/              ← Worker (Hono + Drizzle + D1)
    └── src/
        ├── entities/      (tabelas / tipos)
        ├── repositories/  (acesso a dados)
        ├── services/      (regras: cálculo Simples, numeração)
        └── routes/        (endpoints)
```

## Modelo de dados
- **clientes**: id, nome, cpf_cnpj, telefone, email, cnae_id
- **enderecos**: id, cliente_id, logradouro, numero, bairro, cidade, uf, cep, principal
- **cnae**: id, codigo, descricao, anexo, sujeito_fator_r
- **faixas_simples**: anexo, faixa, receita_min, receita_max, aliquota_nominal, parcela_deduzir
- **parametros**: rbt12, fator_r, data_atualizacao
- **propostas**: id, numero (ex. 2026/0001), cliente_id, endereco_id, data, validade, status,
  condicoes_pagamento, subtotal, impostos, total
- **itens_proposta**: id, proposta_id, descricao, quantidade, valor_unitario
- **impostos_proposta**: "foto" do cálculo usado (anexo, alíquota efetiva, valor) — não muda se a tabela mudar

## Cálculo — Simples Nacional
Alíquota efetiva = (RBT12 × alíquota nominal − parcela a deduzir) ÷ RBT12
CNAE → Anexo (I–V); Fator R pode mover atividade entre Anexo III e V.

## Fases
- [ ] **Fase 0** — Ambiente (Node, Angular CLI, Wrangler, Git, conta Cloudflare)
- [ ] **Fase 1** — Criar projetos web/api, banco D1, tabelas, cadastros (clientes, endereços, CNAE)
- [ ] **Fase 2** — Nova proposta: itens, cálculo Simples, PDF com logo
- [ ] **Fase 3** — Histórico, busca/filtros, reemissão de PDF, backup
- [ ] **Fase 4** — Deploy, Cloudflare Access, instalação no iPhone

## Pendências com a contadora
- [ ] Anexo(s) de cada CNAE e se o Fator R se aplica
- [ ] Particularidades do ISS no município
- [ ] Impostos embutidos no preço ou destacados na proposta
- [ ] RBT12 atual

## Pendências do responsável
- [ ] Modelo atual da proposta (PDF) e logo

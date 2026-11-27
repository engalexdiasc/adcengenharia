-- =====================================================================
-- Seed inicial — ADC Propostas
-- Pode ser executada mais de uma vez: não sobrescreve empresa,
-- parâmetros e CNAEs já ajustados; recarrega as tabelas do Simples.
-- Fonte das tabelas: LC 123/2006 (redação LC 155/2016 e alterações da
-- reforma tributária), texto consolidado do Senado Federal.
-- =====================================================================

-- ---------------------------------------------------------------------
-- Empresa (cabeçalho, rodapé e assinatura do PDF)
-- ---------------------------------------------------------------------
INSERT OR IGNORE INTO empresa
  (id, razao_social, nome_fantasia, cnpj, logradouro, numero, bairro, cidade, uf, cep, telefone, email, rodape)
VALUES
  (1,
   'A D DA CRUZ ADC ENGENHARIA E SOLUÇÕES INTEGRADAS',
   'ADC Engenharia e Soluções Integradas',
   '69991023000101',
   'R 3', '812', 'Setor Coimbra', 'Araguaína', 'TO', '77826572',
   '(63) 99227-7988',
   'adcengsolucoesintegradas@gmail.com',
   'Projetos elétricos • Obras e manutenção • Energia solar • Alta e média tensão • Comércio de materiais elétricos • Transporte de cargas • Consultoria, laudos e fiscalização');

-- ---------------------------------------------------------------------
-- Parâmetros (RBT12 e folha: preencher com os valores da contadora)
-- ---------------------------------------------------------------------
INSERT OR IGNORE INTO parametros
  (id, rbt12_centavos, folha12_centavos, despesas_padrao_bp, margem_padrao_bp, validade_padrao_dias,
   condicao_pagamento_padrao, prazo_execucao_padrao, local_execucao_padrao,
   frete_condicao_padrao, garantia_padrao, observacoes_padrao)
VALUES
  (1, 0, 0, 0, 0, 10,
   'À vista / a combinar',
   'A definir após aprovação',
   'Conforme endereço do cliente',
   'Por conta do cliente (CIF/FOB a definir)',
   'Conforme fabricante / serviços conforme contrato',
   'Valores sujeitos a alteração sem aviso prévio após o prazo de validade. Este documento é uma proposta comercial e não possui valor fiscal.');

-- ---------------------------------------------------------------------
-- CNAEs da ADC
--   regra 'fator_r': anexo III se Fator R >= 28%, senão anexo V
--   regra 'transporte_icms': anexo III sem ISS + ICMS do anexo I
--   PROVISÓRIO até confirmação da contadora: 43.21-5-00 no anexo III
--   e material elétrico sem ICMS-ST
-- ---------------------------------------------------------------------
INSERT INTO cnae (codigo, descricao, anexo, regra, icms_st) VALUES
  ('71.12-0-00', 'Serviços de engenharia', 'V', 'fator_r', 0),
  ('43.21-5-00', 'Instalação e manutenção elétrica', 'III', 'normal', 0),
  ('45.20-0-01', 'Serviços de manutenção e reparação mecânica de veículos automotores', 'III', 'normal', 0),
  ('46.73-7-00', 'Comércio atacadista de material elétrico', 'I', 'normal', 0),
  ('47.42-3-00', 'Comércio varejista de material elétrico', 'I', 'normal', 0),
  ('49.30-2-01', 'Transporte rodoviário de carga, exceto produtos perigosos e mudanças, municipal', 'III', 'normal', 0),
  ('49.30-2-02', 'Transporte rodoviário de carga, exceto produtos perigosos e mudanças, intermunicipal, interestadual e internacional', 'III', 'transporte_icms', 0)
ON CONFLICT(codigo) DO NOTHING;

-- ---------------------------------------------------------------------
-- Tabelas do Simples (recarga completa)
-- ---------------------------------------------------------------------
DELETE FROM reparticao_simples;
DELETE FROM faixas_simples;

-- Faixas: valores iguais nos dois períodos, exceto a 6ª faixa (ajustada abaixo)
WITH
  f(anexo, faixa, ate, bp, parcela) AS (VALUES
    ('I',   1,  18000000,  400,        0), ('I',   2,  36000000,  730,   594000),
    ('I',   3,  72000000,  950,  1386000), ('I',   4, 180000000, 1070,  2250000),
    ('I',   5, 360000000, 1430,  8730000), ('I',   6, 480000000, 1900, 37800000),
    ('III', 1,  18000000,  600,        0), ('III', 2,  36000000, 1120,   936000),
    ('III', 3,  72000000, 1350,  1764000), ('III', 4, 180000000, 1600,  3564000),
    ('III', 5, 360000000, 2100, 12564000), ('III', 6, 480000000, 3300, 64800000),
    ('IV',  1,  18000000,  450,        0), ('IV',  2,  36000000,  900,   810000),
    ('IV',  3,  72000000, 1020,  1242000), ('IV',  4, 180000000, 1400,  3978000),
    ('IV',  5, 360000000, 2200, 18378000), ('IV',  6, 480000000, 3300, 82800000),
    ('V',   1,  18000000, 1550,        0), ('V',   2,  36000000, 1800,   450000),
    ('V',   3,  72000000, 1950,   990000), ('V',   4, 180000000, 2050,  1710000),
    ('V',   5, 360000000, 2300,  6210000), ('V',   6, 480000000, 3050, 54000000)
  ),
  p(ini, fim) AS (VALUES (2018, 2026), (2027, 2028))
INSERT INTO faixas_simples
  (anexo, faixa, receita_ate_centavos, aliquota_nominal_bp, parcela_deduzir_centavos, vigencia_inicio, vigencia_fim)
SELECT f.anexo, f.faixa, f.ate, f.bp, f.parcela, p.ini, p.fim FROM f CROSS JOIN p;

-- Em 2027-2028 a 6ª faixa de todos os anexos fica 0,10 p.p. menor
-- (I: 18,90% | III: 32,90% | IV: 32,90% | V: 30,40%)
UPDATE faixas_simples SET aliquota_nominal_bp = aliquota_nominal_bp - 10
WHERE faixa = 6 AND vigencia_inicio = 2027;

--- Repartição: carregada numa tabela de apoio (uma linha por anexo/faixa/período)
-- e depois convertida em uma linha por tributo
DROP TABLE IF EXISTS _seed_reparticao;
CREATE TABLE _seed_reparticao (
  anexo TEXT, faixa INTEGER, ini INTEGER, fim INTEGER,
  irpj INTEGER, csll INTEGER, cofins INTEGER, pis INTEGER,
  cbs INTEGER, ibs INTEGER, cpp INTEGER, iss INTEGER, icms INTEGER
);

INSERT INTO _seed_reparticao VALUES
  -- ===== 2018 a 2026 =====
  ('I',  1,2018,2026,  550, 350,1274, 276,NULL,NULL,4150,NULL,3400),
  ('I',  2,2018,2026,  550, 350,1274, 276,NULL,NULL,4150,NULL,3400),
  ('I',  3,2018,2026,  550, 350,1274, 276,NULL,NULL,4200,NULL,3350),
  ('I',  4,2018,2026,  550, 350,1274, 276,NULL,NULL,4200,NULL,3350),
  ('I',  5,2018,2026,  550, 350,1274, 276,NULL,NULL,4200,NULL,3350),
  ('I',  6,2018,2026, 1350,1000,2827, 613,NULL,NULL,4210,NULL,NULL),
  ('III',1,2018,2026,  400, 350,1282, 278,NULL,NULL,4340,3350,NULL),
  ('III',2,2018,2026,  400, 350,1405, 305,NULL,NULL,4340,3200,NULL),
  ('III',3,2018,2026,  400, 350,1364, 296,NULL,NULL,4340,3250,NULL),
  ('III',4,2018,2026,  400, 350,1364, 296,NULL,NULL,4340,3250,NULL),
  ('III',5,2018,2026,  400, 350,1282, 278,NULL,NULL,4340,3350,NULL),
  ('III',6,2018,2026, 3500,1500,1603, 347,NULL,NULL,3050,NULL,NULL),
  ('IV', 1,2018,2026, 1880,1520,1767, 383,NULL,NULL,NULL,4450,NULL),
  ('IV', 2,2018,2026, 1980,1520,2055, 445,NULL,NULL,NULL,4000,NULL),
  ('IV', 3,2018,2026, 2080,1520,1973, 427,NULL,NULL,NULL,4000,NULL),
  ('IV', 4,2018,2026, 1780,1920,1890, 410,NULL,NULL,NULL,4000,NULL),
  ('IV', 5,2018,2026, 1880,1920,1808, 392,NULL,NULL,NULL,4000,NULL),
  ('IV', 6,2018,2026, 5350,2150,2055, 445,NULL,NULL,NULL,NULL,NULL),
  ('V',  1,2018,2026, 2500,1500,1410, 305,NULL,NULL,2885,1400,NULL),
  ('V',  2,2018,2026, 2300,1500,1410, 305,NULL,NULL,2785,1700,NULL),
  ('V',  3,2018,2026, 2400,1500,1492, 323,NULL,NULL,2385,1900,NULL),
  ('V',  4,2018,2026, 2100,1500,1574, 341,NULL,NULL,2385,2100,NULL),
  ('V',  5,2018,2026, 2300,1250,1410, 305,NULL,NULL,2385,2350,NULL),
  ('V',  6,2018,2026, 3500,1550,1644, 356,NULL,NULL,2950,NULL,NULL),
  -- ===== 2027 a 2028 (CBS/IBS no lugar de PIS/Cofins) =====
  ('I',  1,2027,2028,  550, 350,NULL,NULL,1533,  17,4150,NULL,3400),
  ('I',  2,2027,2028,  550, 350,NULL,NULL,1533,  17,4150,NULL,3400),
  ('I',  3,2027,2028,  550, 350,NULL,NULL,1533,  17,4200,NULL,3350),
  ('I',  4,2027,2028,  550, 350,NULL,NULL,1533,  17,4200,NULL,3350),
  ('I',  5,2027,2028,  550, 350,NULL,NULL,1533,  17,4200,NULL,3350),
  ('I',  6,2027,2028, 1358,1006,NULL,NULL,3402,NULL,4234,NULL,NULL),
  ('III',1,2027,2028,  400, 350,NULL,NULL,1543,  17,4340,3350,NULL),
  ('III',2,2027,2028,  400, 350,NULL,NULL,1691,  19,4340,3200,NULL),
  ('III',3,2027,2028,  400, 350,NULL,NULL,1642,  19,4340,3250,NULL),
  ('III',4,2027,2028,  400, 350,NULL,NULL,1642,  19,4340,3250,NULL),
  ('III',5,2027,2028,  400, 350,NULL,NULL,1543,  17,4340,3350,NULL),
  ('III',6,2027,2028, 3509,1504,NULL,NULL,1929,NULL,3058,NULL,NULL),
  ('IV', 1,2027,2028, 1880,1520,NULL,NULL,2126,  24,NULL,4450,NULL),
  ('IV', 2,2027,2028, 1980,1520,NULL,NULL,2473,  27,NULL,4000,NULL),
  ('IV', 3,2027,2028, 2080,1520,NULL,NULL,2374,  26,NULL,4000,NULL),
  ('IV', 4,2027,2028, 1780,1920,NULL,NULL,2275,  25,NULL,4000,NULL),
  ('IV', 5,2027,2028, 1880,1920,NULL,NULL,2176,  24,NULL,4000,NULL),
  ('IV', 6,2027,2028, 5371,2159,NULL,NULL,2470,NULL,NULL,NULL,NULL),
  ('V',  1,2027,2028, 2500,1500,NULL,NULL,1696,  19,2885,1400,NULL),
  ('V',  2,2027,2028, 2300,1500,NULL,NULL,1696,  19,2785,1700,NULL),
  ('V',  3,2027,2028, 2400,1500,NULL,NULL,1795,  20,2385,1900,NULL),
  ('V',  4,2027,2028, 2100,1500,NULL,NULL,1894,  21,2385,2100,NULL),
  ('V',  5,2027,2028, 2300,1250,NULL,NULL,1696,  19,2385,2350,NULL),
  ('V',  6,2027,2028, 3510,1554,NULL,NULL,1978,NULL,2958,NULL,NULL);

INSERT INTO reparticao_simples (anexo, faixa, tributo, percentual_bp, vigencia_inicio, vigencia_fim)
  SELECT anexo, faixa, 'IRPJ', irpj, ini, fim FROM _seed_reparticao WHERE irpj IS NOT NULL;
INSERT INTO reparticao_simples (anexo, faixa, tributo, percentual_bp, vigencia_inicio, vigencia_fim)
  SELECT anexo, faixa, 'CSLL', csll, ini, fim FROM _seed_reparticao WHERE csll IS NOT NULL;
INSERT INTO reparticao_simples (anexo, faixa, tributo, percentual_bp, vigencia_inicio, vigencia_fim)
  SELECT anexo, faixa, 'COFINS', cofins, ini, fim FROM _seed_reparticao WHERE cofins IS NOT NULL;
INSERT INTO reparticao_simples (anexo, faixa, tributo, percentual_bp, vigencia_inicio, vigencia_fim)
  SELECT anexo, faixa, 'PIS', pis, ini, fim FROM _seed_reparticao WHERE pis IS NOT NULL;
INSERT INTO reparticao_simples (anexo, faixa, tributo, percentual_bp, vigencia_inicio, vigencia_fim)
  SELECT anexo, faixa, 'CBS', cbs, ini, fim FROM _seed_reparticao WHERE cbs IS NOT NULL;
INSERT INTO reparticao_simples (anexo, faixa, tributo, percentual_bp, vigencia_inicio, vigencia_fim)
  SELECT anexo, faixa, 'IBS', ibs, ini, fim FROM _seed_reparticao WHERE ibs IS NOT NULL;
INSERT INTO reparticao_simples (anexo, faixa, tributo, percentual_bp, vigencia_inicio, vigencia_fim)
  SELECT anexo, faixa, 'CPP', cpp, ini, fim FROM _seed_reparticao WHERE cpp IS NOT NULL;
INSERT INTO reparticao_simples (anexo, faixa, tributo, percentual_bp, vigencia_inicio, vigencia_fim)
  SELECT anexo, faixa, 'ISS', iss, ini, fim FROM _seed_reparticao WHERE iss IS NOT NULL;
INSERT INTO reparticao_simples (anexo, faixa, tributo, percentual_bp, vigencia_inicio, vigencia_fim)
  SELECT anexo, faixa, 'ICMS', icms, ini, fim FROM _seed_reparticao WHERE icms IS NOT NULL;

DROP TABLE _seed_reparticao;
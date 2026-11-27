CREATE TABLE `clientes` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`tipo_pessoa` text DEFAULT 'PJ' NOT NULL,
	`razao_social` text NOT NULL,
	`nome_fantasia` text,
	`cpf_cnpj` text,
	`ie_rg` text,
	`contato_nome` text,
	`telefone` text,
	`email` text,
	`observacoes` text,
	`ativo` integer DEFAULT true NOT NULL,
	`criado_em` text DEFAULT (CURRENT_TIMESTAMP) NOT NULL,
	`atualizado_em` text DEFAULT (CURRENT_TIMESTAMP) NOT NULL
);
--> statement-breakpoint
CREATE UNIQUE INDEX `clientes_cpf_cnpj_unique` ON `clientes` (`cpf_cnpj`);--> statement-breakpoint
CREATE TABLE `cnae` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`codigo` text NOT NULL,
	`descricao` text NOT NULL,
	`anexo` text NOT NULL,
	`regra` text DEFAULT 'normal' NOT NULL,
	`icms_st` integer DEFAULT false NOT NULL,
	`ativo` integer DEFAULT true NOT NULL
);
--> statement-breakpoint
CREATE UNIQUE INDEX `cnae_codigo_unique` ON `cnae` (`codigo`);--> statement-breakpoint
CREATE TABLE `empresa` (
	`id` integer PRIMARY KEY NOT NULL,
	`razao_social` text NOT NULL,
	`nome_fantasia` text,
	`cnpj` text NOT NULL,
	`inscricao_estadual` text,
	`inscricao_municipal` text,
	`logradouro` text,
	`numero` text,
	`bairro` text,
	`cidade` text,
	`uf` text,
	`cep` text,
	`telefone` text,
	`email` text,
	`rodape` text,
	`atualizado_em` text DEFAULT (CURRENT_TIMESTAMP) NOT NULL
);
--> statement-breakpoint
CREATE TABLE `enderecos` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`cliente_id` integer NOT NULL,
	`descricao` text,
	`logradouro` text NOT NULL,
	`numero` text,
	`complemento` text,
	`bairro` text,
	`cidade` text NOT NULL,
	`uf` text NOT NULL,
	`cep` text,
	`principal` integer DEFAULT false NOT NULL,
	FOREIGN KEY (`cliente_id`) REFERENCES `clientes`(`id`) ON UPDATE no action ON DELETE cascade
);
--> statement-breakpoint
CREATE INDEX `ix_enderecos_cliente` ON `enderecos` (`cliente_id`);--> statement-breakpoint
CREATE TABLE `faixas_simples` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`anexo` text NOT NULL,
	`faixa` integer NOT NULL,
	`receita_ate_centavos` integer NOT NULL,
	`aliquota_nominal_bp` integer NOT NULL,
	`parcela_deduzir_centavos` integer NOT NULL,
	`vigencia_inicio` integer NOT NULL,
	`vigencia_fim` integer
);
--> statement-breakpoint
CREATE UNIQUE INDEX `ux_faixas` ON `faixas_simples` (`anexo`,`faixa`,`vigencia_inicio`);--> statement-breakpoint
CREATE TABLE `impostos_proposta` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`proposta_id` integer NOT NULL,
	`cnae_id` integer,
	`cnae_codigo` text NOT NULL,
	`regra` text NOT NULL,
	`anexo_aplicado` text NOT NULL,
	`faixa` integer NOT NULL,
	`rbt12_centavos` integer NOT NULL,
	`fator_r_bp` integer,
	`aliquota_nominal_bp` integer NOT NULL,
	`parcela_deduzir_centavos` integer NOT NULL,
	`aliquota_efetiva` real NOT NULL,
	`ajustes` text,
	`aliquota_final` real NOT NULL,
	`receita_centavos` integer NOT NULL,
	`valor_centavos` integer NOT NULL,
	FOREIGN KEY (`proposta_id`) REFERENCES `propostas`(`id`) ON UPDATE no action ON DELETE cascade,
	FOREIGN KEY (`cnae_id`) REFERENCES `cnae`(`id`) ON UPDATE no action ON DELETE no action
);
--> statement-breakpoint
CREATE INDEX `ix_impostos_proposta` ON `impostos_proposta` (`proposta_id`);--> statement-breakpoint
CREATE TABLE `itens_proposta` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`proposta_id` integer NOT NULL,
	`ordem` integer NOT NULL,
	`cnae_id` integer NOT NULL,
	`descricao` text NOT NULL,
	`unidade` text DEFAULT 'UN' NOT NULL,
	`quantidade` real DEFAULT 1 NOT NULL,
	`custo_unitario_centavos` integer DEFAULT 0 NOT NULL,
	`valor_unitario_centavos` integer NOT NULL,
	`valor_total_centavos` integer NOT NULL,
	`preco_manual` integer DEFAULT false NOT NULL,
	FOREIGN KEY (`proposta_id`) REFERENCES `propostas`(`id`) ON UPDATE no action ON DELETE cascade,
	FOREIGN KEY (`cnae_id`) REFERENCES `cnae`(`id`) ON UPDATE no action ON DELETE no action
);
--> statement-breakpoint
CREATE INDEX `ix_itens_proposta` ON `itens_proposta` (`proposta_id`);--> statement-breakpoint
CREATE TABLE `parametros` (
	`id` integer PRIMARY KEY NOT NULL,
	`rbt12_centavos` integer DEFAULT 0 NOT NULL,
	`folha12_centavos` integer DEFAULT 0 NOT NULL,
	`competencia` text,
	`despesas_padrao_bp` integer DEFAULT 0 NOT NULL,
	`margem_padrao_bp` integer DEFAULT 0 NOT NULL,
	`validade_padrao_dias` integer DEFAULT 10 NOT NULL,
	`condicao_pagamento_padrao` text,
	`prazo_execucao_padrao` text,
	`local_execucao_padrao` text,
	`frete_condicao_padrao` text,
	`garantia_padrao` text,
	`observacoes_padrao` text,
	`atualizado_em` text DEFAULT (CURRENT_TIMESTAMP) NOT NULL
);
--> statement-breakpoint
CREATE TABLE `propostas` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`numero` text NOT NULL,
	`ano` integer NOT NULL,
	`sequencial` integer NOT NULL,
	`status` text DEFAULT 'rascunho' NOT NULL,
	`data_emissao` text NOT NULL,
	`validade_dias` integer NOT NULL,
	`cliente_id` integer NOT NULL,
	`endereco_id` integer,
	`cliente_snapshot` text,
	`ac_nome` text,
	`ac_telefone` text,
	`despesas_bp` integer DEFAULT 0 NOT NULL,
	`margem_bp` integer DEFAULT 0 NOT NULL,
	`subtotal_centavos` integer DEFAULT 0 NOT NULL,
	`desconto_bp` integer DEFAULT 0 NOT NULL,
	`desconto_centavos` integer DEFAULT 0 NOT NULL,
	`frete_centavos` integer DEFAULT 0 NOT NULL,
	`frete_cnae_id` integer,
	`total_centavos` integer DEFAULT 0 NOT NULL,
	`custo_total_centavos` integer DEFAULT 0 NOT NULL,
	`impostos_centavos` integer DEFAULT 0 NOT NULL,
	`lucro_estimado_centavos` integer DEFAULT 0 NOT NULL,
	`condicao_pagamento` text,
	`prazo_execucao` text,
	`local_execucao` text,
	`frete_condicao` text,
	`garantia` text,
	`observacoes` text,
	`data_envio` text,
	`data_aceite` text,
	`aceite_nome` text,
	`criado_em` text DEFAULT (CURRENT_TIMESTAMP) NOT NULL,
	`atualizado_em` text DEFAULT (CURRENT_TIMESTAMP) NOT NULL,
	FOREIGN KEY (`cliente_id`) REFERENCES `clientes`(`id`) ON UPDATE no action ON DELETE no action,
	FOREIGN KEY (`endereco_id`) REFERENCES `enderecos`(`id`) ON UPDATE no action ON DELETE no action,
	FOREIGN KEY (`frete_cnae_id`) REFERENCES `cnae`(`id`) ON UPDATE no action ON DELETE no action
);
--> statement-breakpoint
CREATE UNIQUE INDEX `propostas_numero_unique` ON `propostas` (`numero`);--> statement-breakpoint
CREATE UNIQUE INDEX `ux_propostas_ano_seq` ON `propostas` (`ano`,`sequencial`);--> statement-breakpoint
CREATE INDEX `ix_propostas_cliente` ON `propostas` (`cliente_id`);--> statement-breakpoint
CREATE INDEX `ix_propostas_status` ON `propostas` (`status`);--> statement-breakpoint
CREATE INDEX `ix_propostas_data` ON `propostas` (`data_emissao`);--> statement-breakpoint
CREATE TABLE `reparticao_simples` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`anexo` text NOT NULL,
	`faixa` integer NOT NULL,
	`tributo` text NOT NULL,
	`percentual_bp` integer NOT NULL,
	`vigencia_inicio` integer NOT NULL,
	`vigencia_fim` integer
);
--> statement-breakpoint
CREATE UNIQUE INDEX `ux_reparticao` ON `reparticao_simples` (`anexo`,`faixa`,`tributo`,`vigencia_inicio`);--> statement-breakpoint
CREATE TABLE `sequencia_propostas` (
	`ano` integer PRIMARY KEY NOT NULL,
	`ultimo_numero` integer DEFAULT 0 NOT NULL
);

# Registro de decisões e correções

Cada entrada tem um número (`D-NNN`), citado no comentário do código alterado. Formato: contexto, evidência, decisão, efeito nos números, commit.

---

## D-001 — Chaves de API fora do código (2026-11-15)

- **Contexto:** `library_sp_market.R` tinha duas chaves escritas no código (linhas 18–19): Google (geocodificação, Places) e Mapbox.
- **Evidência:** leitura do arquivo original em `sp_market_analysis/library_sp_market.R`.
- **Decisão:** as chaves foram movidas para `1_pipeline_R/.Renviron`, que o `.gitignore` exclui. A `library` passa a ler o arquivo com `readRenviron(".Renviron")` logo depois do `setwd()`. `.Renviron.example` documenta as variáveis (`GOOGLE_API_KEY`, `GOOGLEGEOCODE_API_KEY`, `MAPBOX_API_KEY`).
- **Diferença em relação ao original:** só as linhas 18–19 da `library_sp_market.R` (substituídas por três linhas). Todo o resto é idêntico byte a byte ao arquivo do Drive.
- **Efeito nos números:** nenhum.
- **Chaves atuais mantidas** (decisão do Guilherme em 2026-11-15: não gerar chaves novas).
- **Commit:** o mesmo que introduz os scripts no repositório (as chaves nunca entraram no histórico do Git).

---

## D-002 — Caminho dos dados via `SP_DATA_DIR` (2026-11-19) — corrige P-07

- **Contexto:** os quatro scripts montavam a pasta dos dados como `getwd()` + `"/DB"` (a `library` faz `setwd()` para a pasta do script). Dentro do repositório essa pasta não existe; os scripts só rodavam a partir de `sp_market_analysis` no Drive. O `dir_itbi` era montado à parte, como `dir_raiz` + `"/db/itbi"` (minúsculas; no Windows dá na mesma pasta).
- **Evidência:** 0001 l. 25–27 e 30; 0002 l. 36–38 e 41; 0003 l. 28–30 e 33; 0004 l. 14–16, 19 e 25 (`dir_shiny_itbi`).
- **Decisão:**
  - `dir_db <- Sys.getenv("SP_DATA_DIR")`, com `stop()` se a variável estiver vazia ou a pasta não existir. A variável fica em `1_pipeline_R/.Renviron` (fora do Git), lido pela `library` (l. 19); modelo em `.Renviron.example`. Valor atual: `G:/My Drive/data/sync_onedrive/RCoding/sp_market_analysis/DB`.
  - `dir_itbi <- file.path(dir_db, "itbi")` (necessário: `dir_raiz` agora é o repositório). Resolve, só para essa linha, a parte de maiúsculas da P-19.
  - 0004: `dir_shiny_itbi <- file.path(dirname(dir_db), "shiny_itbi")`, para continuar gravando em `sp_market_analysis/shiny_itbi`, como antes.
  - `dir_raiz <- getwd()` continua (pasta do repositório); `dir_sub` sai. O `setwd(this.dir())` e o `dir_base` da `library` (l. 13, usado só na função do Zap) ficam como estão.
- **Teste:** `1_pipeline_R/inspecao/05_teste_caminhos_D-002.R` (somente leitura). Avalia só as atribuições `dir_*` de cada script, na versão original (pasta do Drive) e na corrigida (repositório + `.Renviron`), e compara. Resultado em 2026-11-19: todos os caminhos iguais nos quatro scripts (comparação sem distinguir maiúsculas), todas as pastas existem exceto `dir_lotes` (`mapas_sp/geosampa_jul_2024/lotes`), que também não existe no original e não é usada em nenhum script; o `stop()` dispara com a variável vazia.
- **Efeito nos números:** nenhum (só caminhos; nenhum dado lido ou gravado).
- **Nota:** em 2026-11-19 o repositório no Google Drive (`Downloads/__Skills_AI/IPTU_ITBI`) apareceu corrompido (scripts e documentos sumidos, `.git` sem `HEAD` e sem objetos). Foi clonado de novo do GitHub em `C:\Users\gvila\repos\sp_iptu_itbi`, fora do Drive; os dados continuam no Drive, apontados por `SP_DATA_DIR`. O `.Renviron` foi recriado só com `SP_DATA_DIR`; as chaves de API precisam ser copiadas de volta pelo Guilherme.
- **Commit:** este.

---

## D-003 — Precedência do pipe em `preco_m2_declarado` (2026-11-19) — corrige P-01

- **Contexto:** em `0003`, `x / area / (proporcao/100) %>% round(0) %>% as.integer()`. Como `%>%` tem precedência maior que `/`, o arredondamento caía sobre `proporcao/100`, que vira 0 abaixo de 100%, e o preço saía infinito.
- **Evidência:** inspeção de 2026-11-15: em 2025, 88.125 infinitos para 88.386 guias com proporção < 100%. `preco_m2` (mesma fórmula, sem arredondamento) não tem nenhum.
- **Verificação do pressuposto da fórmula** (`inspecao/06_valor_declarado_parte_ou_todo.R`, somente leitura, 2015–2025, só compra e venda): no mesmo prédio (`geo_id` de condomínio) e no mesmo ano, o R$/m² bruto (sem dividir pela proporção) das guias parciais, dividido pela mediana das guias de 100%, fica perto da proporção. Medianas de 2015 a 2025: guias de 25% → 0,17 a 0,29; 33% → 0,26 a 0,32; 50% → 0,41 a 0,45 (cerca de 650 guias por ano); 67% → 0,51 a 0,66; 75% → 0,54 a 0,75. **O valor declarado se refere à parte transmitida**, então dividir pela proporção está certo. A razão fica um pouco abaixo da proporção, o que é consistente com venda de parte entre parentes ou condôminos com desconto.
- **Decisão:** parênteses em volta da divisão (l. 670 atual).
- **Efeito nos números:** `preco_m2_declarado` passa a ser igual a `round(preco_m2)`. Os infinitos somem; o que for infinito (área ou proporção zero) vira `NA` via `as.integer()`. Valores acima de 2,1 bilhões por m² também viram `NA`. Só aparece nas saídas quando o 0003 voltar a rodar.
- **Ressalva aberta (Q-01):** de 2020 em diante, a maioria das guias parciais tem proporção muito pequena (mediana de `vd / venal cheio` cai para 0,05 em 2025, contra `vd / venal proporcional` de 28). Nessas guias o valor declarado não parece proporcional, e dividir pela proporção explode o preço. Antes de séries de preço, usar só as guias de 100% ou cortar as proporções muito pequenas.
- **Commit:** este.

---

## D-004 — Precedência do pipe em `preco_m2_valor_venal` (2026-11-19) — corrige P-02

- **Contexto:** em `0003`, `valor_venal / area %>% round(0) %>% as.integer()` arredondava a área (e a transformava em inteiro) antes da divisão, e não o preço.
- **Evidência:** leitura do código (l. 672 atual).
- **Decisão:** parênteses em volta da divisão. Sem divisão pela proporção: na mesma guia, `venal proporcional / venal / proporção` tem mediana 1 em todos os anos de 2015 a 2025 (`inspecao/06_...`), ou seja, `valor_venal_de_referencia` é o venal do imóvel inteiro.
- **Efeito nos números:** muda pouco no valor (antes a área era arredondada); áreas abaixo de 0,5 m² deixam de virar 0 e de gerar infinito. Só aparece nas saídas quando o 0003 voltar a rodar.
- **Commit:** este.

---

## D-005 — Limpeza de `preco_m2_valor_venal` olhava coluna inexistente (2026-11-19) — corrige P-03

- **Contexto:** em `0003`, a limpeza usava `is.infinite(db_itbi$valor_venal)`. A coluna não existe: o resultado é `NULL`, e `logical(0) | x` dá `logical(0)`, então nenhuma linha era tocada.
- **Evidência:** leitura do código (l. 673 atual); o schema do Parquet do ITBI não tem `valor_venal`.
- **Decisão:** o teste passa a olhar o próprio `preco_m2_valor_venal`.
- **Efeito nos números:** nenhum depois da D-004 (o `as.integer()` já transforma infinito em `NA`); a linha fica como proteção.
- **Commit:** este.

---

## Pendências (problemas encontrados, ainda não corrigidos)

Ordem proposta: primeiro o que muda números, depois robustez, depois limpeza. Cada item vira uma entrada `D-NNN` quando for corrigido.

### Mudam números

| # | Script / linha | Problema | Evidência |
|---|---|---|---|
| P-01 | 0003, l. 666 (**corrigido em D-003**) | `preco_m2_declarado`: o pipe se liga antes da divisão; o arredondamento cai sobre `proporcao/100`, que vira 0 quando a proporção é menor que 100%, e o preço sai infinito | Verificado nos dados: em 2025, 88.125 infinitos para 88.386 guias com proporção < 100%. `preco_m2` (l. 316) não tem infinitos |
| P-02 | 0003, l. 668 (**corrigido em D-004**) | `preco_m2_valor_venal`: mesmo erro de precedência; arredonda a área, não o preço | Leitura do código |
| P-03 | 0003, l. 669 (**corrigido em D-005**) | Usa `db_itbi$valor_venal`, coluna que não existe; a limpeza de infinitos não acontece | Leitura do código (a confirmar em execução) |
| P-04 | 0003, l. 371–392 | `date_release` sai vazio em 100% das linhas (a conversão do nome da aba para data falha) | Verificado em todas as partições do ITBI |
| P-05 | 0002, l. 95 e 126–137 | A conversão de datas é aplicada a `DATA_CADASTRAMENTO` (coluna vazia criada pelo script); a coluna real, `DATA DO CADASTRAMENTO`, fica como texto (`"01/01/25"`) | Verificado no IPTU 2025 |
| P-06 | 0002, l. 84–95 e 120 | 11 colunas com sublinhado são criadas vazias em todos os anos (`VALOR_TOTAL`, `VALOR_TERRENO`, `VALOR_CONSTRUCAO`, `VALOR_M2_TERRENO`, `FRACAO_IDEAL`, `FATOR_OBSOLESCENCIA`, `DATA_CADASTRAMENTO`, `DATA_ULTIMA_ATUALIZACAO`, `ANO_*`), e as conversões numéricas são aplicadas a elas em vez das colunas reais | Verificado: 100% nulas de 1995 a 2025 |

### Robustez

| # | Script / linha | Problema |
|---|---|---|
| P-07 | todos | Caminho dos dados derivado da pasta do script (`this.dir()` + `/DB`); dentro do repositório o caminho não existe. **Corrigido em D-002** (variável `SP_DATA_DIR` no `.Renviron`) |
| P-08 | 0003, l. 422 | `readRDS(...)` sem atribuição: o script só funciona se o `iptu_unique_id` já estiver na memória |
| P-09 | 0003, l. 599 e 680 | `view()` no meio do script interrompe execução automática |
| P-10 | 0003, l. 97–156 | Download do ITBI roda duas vezes, com nomes de arquivo diferentes; `DB/itbi` tem cada ano em dobro |
| P-11 | 0003, l. 701 | `write_dataset` não apaga partições antigas: sobrou `ano=__HIVE_DEFAULT_PARTITION__` (15 linhas vazias, abril de 2026, schema antigo), que quebra a leitura conjunta da pasta |
| P-12 | 0002, l. 62–67 | Apaga `parquet_iptu/` inteira e não recria `por_regiao/` (trecho comentado); a pasta está vazia |
| P-13 | 0002, l. 170–212 | Empilha todos os anos em memória (`dt_snapshot`); não cabe num laptop de 8 GB |
| P-14 | 0003, l. 507 | `geo_id` fica vazio quando `NUMERO DO CONDOMINIO` é NA (a confirmar quantos casos) |

### Limpeza (0001 e library)

| # | Problema |
|---|---|
| P-15 | 0001, l. 97–101: `x[is.null(x)] <- ""` não faz nada (`is.null` avalia o vetor inteiro); hoje sem dano |
| P-16 | 0001, l. 64: `ibge_agregado_por_cep` é lido e nunca usado; o cabeçalho promete um `cep_databank_sp` que não é gerado |
| P-17 | 0001, l. 124 e 135: `ibge_cidade_sp_unique_addresses` é criado como objeto espacial e logo sobrescrito por uma deduplicação sem geometria |
| P-18 | 0001: comentário diz "máximo", código usa média de lat/lon; moda de `NUM_ENDERECO` por rua não tem significado |
| P-19 | todos: `dir_itbi` usa `/db/itbi` (minúsculas) e o resto `/DB`; `TZ = "Brazil/East"` é nome de fuso obsoleto (`America/Sao_Paulo`) |
| P-20 | library: lista de ~70 pacotes instalados e carregados sempre, inclusive alguns fora do CRAN (`splashr`, `google_places`, `ggplotgui`); muitas funções são de outros projetos (Airbnb, Zap) |

### Questões de método abertas (não são bugs)

- **Q-01:** a fatia de guias de ITBI com proporção transmitida abaixo de 100% fica entre 11% e 15% de 2006 a 2019 e sobe para 18% (2020), 23% (2021), 34% (2022) e 42% (2025). Verificar se uma mesma venda aparece em várias guias antes de séries de preço e volume.
- **Q-02:** o IPTU não tem valor venal total. Definir a fórmula de cálculo a partir das áreas e dos valores do m².
- **Q-03:** o número de imóveis cai de 2020 (3.498.644) para 2021 (3.489.273), único ano de queda na série.

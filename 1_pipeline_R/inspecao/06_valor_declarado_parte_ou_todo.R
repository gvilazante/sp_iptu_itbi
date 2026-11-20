# =============================================================================
# 06_valor_declarado_parte_ou_todo.R — SOMENTE LEITURA (2026-11-19)
# Pergunta: nas guias de ITBI com proporção transmitida < 100%, o valor
# declarado se refere à parte transmitida ou ao imóvel inteiro?
#
# Teste 1 (sugerido pelo Guilherme): dentro do mesmo prédio (geo_id de
#   condomínio, "C") e do mesmo ano, compara o R$/m² bruto (valor declarado /
#   área construída, SEM dividir pela proporção) das guias parciais com a
#   mediana das guias de 100%. Se o valor for da parte, a razão fica perto da
#   proporção (0,5 numa guia de 50%); se for do todo, perto de 1.
# Teste 2: na mesma guia, compara o valor venal proporcional com o venal
#   cheio, e verifica com qual dos dois a base de cálculo bate.
#
# Lê o Parquet do ITBI ano a ano, só as colunas necessárias. Não grava nada.
# =============================================================================

suppressPackageStartupMessages({ library(arrow); library(data.table) })

dir_itbi <- "G:/My Drive/data/sync_onedrive/RCoding/sp_market_analysis/DB/core_output/parquet_itbi"
anos <- 2015:2025
cols <- c("geo_id", "natureza_de_transacao", "valor_de_transacao_declarado_pelo_contribuinte",
          "area_construida_m2", "proporcao_transmitida_percent", "valor_venal_de_referencia",
          "valor_venal_de_referencia_proporcional", "base_de_calculo_adotada")

res1 <- list(); res2 <- list()
for (a in anos) {
  f <- list.files(file.path(dir_itbi, paste0("ano=", a)), full.names = TRUE)
  d <- rbindlist(lapply(f, function(x) as.data.table(read_parquet(x, col_select = all_of(cols)))))
  setnames(d, cols, c("geo_id", "natureza", "vd", "area", "p", "vv", "vvp", "base"))
  d <- d[grepl("compra e venda", natureza, ignore.case = TRUE) &
           vd > 0 & area > 0 & p > 0 & p <= 100]

  # Teste 1: prédios (geo_id de condomínio) com pelo menos 5 vendas de 100% no ano
  d1 <- d[grepl("C", geo_id)]
  d1[, rm2 := vd / area]
  ref <- d1[p == 100, .(med100 = median(rm2), n100 = .N), by = geo_id][n100 >= 5]
  parc <- merge(d1[p < 100], ref, by = "geo_id")
  parc[, faixa := fcase(abs(p - 50) < 0.5, "50%",
                        abs(p - 100/3) < 0.5, "33%",
                        abs(p - 25) < 0.5, "25%",
                        abs(p - 200/3) < 0.5, "67%",
                        abs(p - 75) < 0.5, "75%",
                        default = "outras")]
  res1[[as.character(a)]] <- parc[, .(ano = a, guias = .N, predios = uniqueN(geo_id),
                                      prop_mediana = median(p) / 100,
                                      razao_mediana = median(rm2 / med100)), by = faixa]

  # Teste 2: guias parciais, todas
  dp <- d[p < 100 & vv > 0]
  res2[[as.character(a)]] <- dp[, .(
    ano = a, guias = .N,
    vvp_sobre_vv_div_p = median(vvp / vv / (p / 100), na.rm = TRUE),  # 1 = vvp é a parte do venal
    base_igual_vd   = mean(abs(base - vd) < 1, na.rm = TRUE),
    base_igual_vvp  = mean(abs(base - vvp) < 1, na.rm = TRUE),
    vd_maior_vvp    = mean(vd > vvp, na.rm = TRUE),
    vd_sobre_vvp_med = median(vd / vvp, na.rm = TRUE),
    vd_sobre_vv_med  = median(vd / vv, na.rm = TRUE)
  )]
  rm(d, d1, parc, dp); invisible(gc())
}

options(width = 160)
cat("\n== Teste 1: R$/m2 bruto da guia parcial / mediana das guias de 100% no mesmo predio e ano ==\n")
cat("   (razao ~ proporcao => valor e da parte; razao ~ 1 => valor e do todo)\n")
t1 <- rbindlist(res1)
setorder(t1, faixa, ano)
print(t1[faixa != "outras"], digits = 3)
cat("\nTodas as faixas juntas, por ano:\n")
print(rbindlist(res1)[, .(guias = sum(guias)), by = ano])

cat("\n== Teste 2: base de calculo e valor venal nas guias parciais ==\n")
print(rbindlist(res2), digits = 3)

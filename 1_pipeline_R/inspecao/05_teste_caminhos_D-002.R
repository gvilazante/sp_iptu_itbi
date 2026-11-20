# =============================================================================
# 05_teste_caminhos_D-002.R — SOMENTE LEITURA
# Objetivo: conferir a correção D-002 (caminho dos dados via SP_DATA_DIR).
# Para cada script do pipeline, avalia só as atribuições de caminho (dir_* <-)
# em duas versões e compara:
#   - original: o script da pasta do Drive, com getwd() = pasta do Drive;
#   - corrigida: o script do repositório, com SP_DATA_DIR lido do .Renviron.
# Não lê dados, não grava nada. Rodar de dentro de 1_pipeline_R/.
# =============================================================================

dir_original <- "G:/My Drive/data/sync_onedrive/RCoding/sp_market_analysis"
readRenviron(".Renviron")
cat("SP_DATA_DIR =", Sys.getenv("SP_DATA_DIR"), "\n\n")

scripts <- c("0001_extract_ibge_addresses_2025.R",
             "0002_extract_iptu_2026.R",
             "0003_extract_itbi_improve_iptu_2026.R",
             "0004_analise_vendas_por_cep_ou_raio_2026.R")

# Avalia, em ordem, as expressões de nível superior que atribuem dir_* ou que
# são o if/stop da D-002. Todo o resto do script é ignorado.
caminhos <- function(arquivo, wd) {
  env <- new.env()
  env$getwd <- function() wd # getwd() do script passa a devolver 'wd'
  # Os scripts são Latin-1; no R 4.6 (locale UTF-8) o parse() ignora encoding=,
  # então o texto é convertido antes
  txt <- iconv(readLines(arquivo, warn = FALSE), from = "latin1", to = "UTF-8")
  for (e in parse(text = txt, keep.source = FALSE)) {
    eh_dir <- is.call(e) && identical(e[[1]], as.name("<-")) &&
      is.name(e[[2]]) && startsWith(as.character(e[[2]]), "dir_")
    eh_stop <- is.call(e) && identical(e[[1]], as.name("if")) &&
      grepl("SP_DATA_DIR", paste(deparse(e), collapse = " "))
    if (eh_dir || eh_stop) eval(e, env)
  }
  v <- mget(grep("^dir_", ls(env), value = TRUE), envir = env)
  v[setdiff(names(v), c("dir_raiz", "dir_sub"))] # dir_raiz/dir_sub mudam de propósito
}

# Comparação sem diferenciar maiúsculas (o Windows não diferencia: /db = /DB)
norm <- function(x) tolower(normalizePath(x, winslash = "/", mustWork = FALSE))

tudo_ok <- TRUE
for (s in scripts) {
  antes  <- caminhos(file.path(dir_original, s), wd = dir_original)
  depois <- caminhos(s, wd = getwd())
  nomes  <- union(names(antes), names(depois))
  tab <- data.frame(
    variavel = nomes,
    igual    = sapply(nomes, function(n) !is.null(antes[[n]]) && !is.null(depois[[n]]) &&
                        norm(antes[[n]]) == norm(depois[[n]])),
    existe   = sapply(nomes, function(n) !is.null(depois[[n]]) && dir.exists(depois[[n]])),
    depois   = sapply(nomes, function(n) if (is.null(depois[[n]])) NA else depois[[n]]),
    row.names = NULL
  )
  cat("==", s, "==\n"); print(tab, right = FALSE); cat("\n")
  if (!all(tab$igual)) tudo_ok <- FALSE
}

# O stop() dispara quando a variável falta?
Sys.setenv(SP_DATA_DIR = "")
falhou <- tryCatch({ caminhos(scripts[1], getwd()); FALSE }, error = function(e) TRUE)
cat("stop() com SP_DATA_DIR vazio:", if (falhou) "disparou (ok)" else "NAO disparou", "\n")
cat("Resultado:", if (tudo_ok && falhou) "OK" else "FALHA", "\n")

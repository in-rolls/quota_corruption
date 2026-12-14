# Reconstruct reservation contrasts from printed tables, without microdata.

compute_contrasts <- function(current, previous, interaction) {
  c(
    interaction = interaction,
    both_vs_previous_only = current + interaction,
    both_vs_current_only = previous + interaction,
    both_vs_neither = current + previous + interaction,
    current_only_vs_neither = current,
    previous_only_vs_neither = previous
  )
}

compute_repeated_counts <- function(rows) {
  current <- as.integer(rows$current) - as.integer(rows$current_only)
  previous <- as.integer(rows$previous) - as.integer(rows$previous_only)
  bad <- which(current != previous | current < 0L)
  if (length(bad) > 0L) {
    stop("Inconsistent reservation counts: ", rows$state[bad[1]], call. = FALSE)
  }
  rows$both <- current
  rows
}

main <- function() {
  manifest <- jsonlite::read_json("sources/manifest.json", simplifyVector = TRUE)
  for (name in names(manifest$transcriptions)) {
    observed <- digest::digest(name, algo = "sha256", file = TRUE)
    if (!identical(observed, manifest$transcriptions[[name]]$sha256)) {
      stop("Transcription changed; reverify source: ", name, call. = FALSE)
    }
  }

  t5 <- read.csv("data/table5.csv", stringsAsFactors = FALSE)
  est_list <- lapply(seq_len(nrow(t5)), function(i) {
    r <- t5[i, ]
    vals <- compute_contrasts(
      as.numeric(r$current), as.numeric(r$previous), as.numeric(r$interaction)
    )
    data.frame(
      panel = r$panel,
      outcome = r$outcome,
      contrast = names(vals),
      estimate = unname(vals),
      units = r$units,
      n = r$n,
      standard_error = ifelse(names(vals) == "interaction", r$se_interaction, ""),
      stringsAsFactors = FALSE
    )
  })
  estimates <- do.call(rbind, est_list)

  dir.create("output", showWarnings = FALSE, recursive = TRUE)
  write.csv(estimates, "output/contrasts.csv", row.names = FALSE, quote = FALSE)

  counts <- compute_repeated_counts(read.csv("data/table_a25.csv", stringsAsFactors = FALSE))
  repeated_by_state <- setNames(as.list(counts$both), counts$state)
  summary_obj <- list(
    method = "Arithmetic from rounded author-manuscript tables; no regression run",
    repeated_villages = sum(counts$both),
    states_with_repeated_villages = sum(counts$both > 0L),
    early_adopter_repeated_villages = sum(
      counts$both[as.integer(counts$first_quota_year_as_printed) <= 1994L]
    ),
    current_reserved_villages = sum(as.integer(counts$current)),
    repeated_by_state = repeated_by_state,
    expm1_minus_1_1_percent = 100 * expm1(-1.1),
    log_conversion_scope = paste0(
      "Multiplicative transformed-outcome interaction only; ",
      "not a correction to mean bribe expenditure. Zero coding is unknown."
    ),
    covariance_status = "Unavailable; no uncertainty computed for sums"
  )
  jsonlite::write_json(summary_obj, "output/summary.json", auto_unbox = TRUE, pretty = TRUE)

  labels <- c(
    interaction = "Interaction (reported coefficient)",
    both_vs_previous_only = "Both terms vs previous only",
    both_vs_current_only = "Both terms vs current only",
    both_vs_neither = "Both terms vs neither"
  )
  keep <- estimates$panel == "B" & estimates$outcome == "any_bribe" &
    estimates$contrast %in% names(labels)
  sel <- estimates[keep, ]
  table_lines <- c(
    "| Comparison | Difference, percentage points |",
    "|:--|--:|",
    sprintf("| %s | %.2f |", labels[sel$contrast], 100 * sel$estimate),
    "",
    sprintf(
      paste0(
        "Table A25 implies **%d twice-reserved villages in %d states**, ",
        "including %d in its early-adopter sample."
      ),
      summary_obj$repeated_villages,
      summary_obj$states_with_repeated_villages,
      summary_obj$early_adopter_repeated_villages
    )
  )

  readme <- readLines("README.md", warn = FALSE)
  start <- which(readme == "<!-- TABLE_AUDIT_START -->")
  end <- which(readme == "<!-- TABLE_AUDIT_END -->")
  stopifnot(length(start) == 1L, length(end) == 1L, start < end)
  writeLines(c(readme[seq_len(start)], table_lines, readme[end:length(readme)]), "README.md")
  cli::cli_alert_success(
    "Verified transcriptions; wrote {nrow(estimates)} contrasts and reservation-cell counts."
  )
}

if (sys.nframe() == 0L) main()

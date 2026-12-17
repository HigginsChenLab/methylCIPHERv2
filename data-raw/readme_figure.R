# Workflow figure for the README, computed from the installed package.
#
# README.Rmd sources this file and calls readme_figure() on every render, so
# the counts and the status dots follow the package. A dot is filled when its
# check passes against the installed package, and open when it does not.
#
# Each feature still in development is checked against the name it is
# planned to ship under (PLANNED below). When it ships under another name,
# change the check here, not the figure.

PLANNED <- list(
  training_outcome = c("training_outcome", "outcome_trained"), # list_clocks() column
  clock_table = "codebook", # export
  methods_text = "methods_text" # export
)

# category chips in the scoring card: label -> tag id. a chip lights up once
# list_clock_tags() carries the tag. tags not listed here are added at the end.
CATEGORIES <- c(
  "Chronological age" = "chronological",
  "Mortality" = "mortality",
  "Pace of aging" = "pace",
  "Clinical phenotype" = "phenotype",
  "Gestational age" = "gestational",
  "Mitotic divisions" = "mitotic",
  "Composite bio. age" = "composite",
  "Telomere length" = "telomere",
  "Frailty" = "frailty",
  "Senescence" = "senescence",
  "Intrinsic capacity" = "intrinsic_capacity"
)

STEP_COLS <- c("#5b9cff", "#a78bfa", "#2dd4bf", "#fb923c", "#fbbf24")

# --- facts from the package ----------------------------------------------------

readme_facts <- function() {
  pkg <- "methylCIPHERv2"
  ns <- asNamespace(pkg)
  exports <- getNamespaceExports(pkg)
  has_fn <- function(f) all(f %in% exports)

  cl <- methylCIPHERv2::list_clocks(all_columns = TRUE)
  n_clocks <- nrow(cl)
  filled <- function(col) {
    if (!col %in% names(cl)) {
      return(0L)
    }
    v <- cl[[col]]
    sum(!is.na(v) & nzchar(trimws(as.character(v))))
  }

  tags <- methylCIPHERv2::list_clock_tags()

  # one oracle per model: the reference its fixtures were checked against
  catalog <- get("mc_catalog", envir = ns)
  oracle <- unlist(lapply(catalog, function(e) {
    o <- unique(vapply(e[["fixtures"]], function(z) z[["oracle"]] %||% NA_character_, ""))
    if (!length(o)) NULL else if ("horvath_online" %in% o) "horvath_online" else o[[1L]]
  }))

  ref <- utils::read.csv(system.file("extdata", "clock_reference.csv", package = pkg))

  # the association columns a user actually gets back
  sim <- methylCIPHERv2::sim_DNAm("Horvath1", n = 12L, Age = TRUE)
  res <- suppressWarnings(suppressMessages(
    methylCIPHERv2::calc_clocks(sim[["DNAm"]], "Horvath1", pheno = sim[["pheno"]])
  ))
  assoc <- names(suppressWarnings(methylCIPHERv2::score_associations(res, age = sim[["pheno"]][["Age"]])))

  list(
    version = as.character(utils::packageVersion(pkg)),
    n_clocks = n_clocks,
    n_groups = length(unique(cl[["group_id"]])),
    filled = filled,
    has_fn = has_fn,
    has_col = function(cols) any(cols %in% names(cl)),
    calc_formals = names(formals(methylCIPHERv2::calc_clocks)),
    tags = tags,
    oracle = table(factor(oracle, c("author_code", "frozen_reference", "horvath_online"))),
    ref_clocks = sum(cl[["clock_id"]] %in% ref[["clock"]]),
    ref_k = range(ref[["k_datasets"]]),
    assoc = assoc
  )
}

# --- what each card claims ------------------------------------------------------

# an item is list(label, ok, count). count is "a/b" or NULL.
item <- function(label, ok, count = NULL) list(label = label, ok = isTRUE(ok), count = count)
count_item <- function(label, n, total) item(label, n == total, sprintf("%d/%d", n, total))

readme_cards <- function(f) {
  n <- f[["n_clocks"]]
  list(
    list(
      step = "CHOOSE", heading = "Right clock", tagline = "Fits your cohort",
      items = list(
        count_item("Clock descriptions", f[["filled"]]("description"), n),
        item("Training outcome", f[["has_col"]](PLANNED[["training_outcome"]])),
        count_item("Training cohort", f[["filled"]]("cohort_trained"), n),
        count_item("Age range", f[["filled"]]("age_min_trained"), n),
        count_item("Sex distribution", f[["filled"]]("sex_distribution_trained"), n),
        count_item("Ancestry", f[["filled"]]("ancestry_trained"), n),
        count_item("Health status", f[["filled"]]("health_status_trained"), n),
        count_item("Tissue", f[["filled"]]("tissues_derived"), n),
        count_item("Array type", f[["filled"]]("array_type_trained"), n)
      )
    ),
    list(
      step = "AUDIT DATA", heading = "Quality control", tagline = "No silent gaps",
      items = list(
        item("Drop clocks with too few CpGs", "min_clocks_coverage" %in% f[["calc_formals"]]),
        item("Drop samples with too few CpGs", "min_samples_coverage" %in% f[["calc_formals"]]),
        item("Coverage per clock and per sample", f[["has_fn"]](c("clocks_coverage", "samples_coverage"))),
        item("Beta range, missingness, array identity", f[["has_fn"]]("qc_report")),
        item("Phenotype outliers and impossible values", f[["has_fn"]]("qc_report")),
        item("Sex predicted from DNAm", f[["has_fn"]]("predict_sex"))
      )
    ),
    list(step = "SCORE", heading = NULL, tagline = "Faithful to original", items = list()),
    list(
      step = "AUDIT RESULTS", heading = "Make sense?", tagline = "Age trends verified",
      items = list(
        item(sprintf("Age correlation vs a meta-analysis of %d to %d datasets", f[["ref_k"]][[1L]], f[["ref_k"]][[2L]]),
             "obs_age_r" %in% f[["assoc"]]),
        item("Age slope vs expected", any(grepl("slope", f[["assoc"]]))),
        item("Sex effect vs expected", any(grepl("sex", f[["assoc"]]))),
        count_item("Reference range for every clock", f[["ref_clocks"]], n),
        item("Every NA score explained", f[["has_fn"]]("samples_coverage")),
        item("Clock age outliers flagged", f[["has_fn"]]("qc_report"))
      )
    ),
    list(
      step = "REPORT", heading = "Publication-ready", tagline = "Complete reporting",
      items = list(
        item("HTML QC report with plots", f[["has_fn"]]("qc_report")),
        item("Citations and BibTeX", f[["has_fn"]]("cite_clocks")),
        item("Clock table with descriptions", f[["has_fn"]](PLANNED[["clock_table"]])),
        item("Standardized methods text", f[["has_fn"]](PLANNED[["methods_text"]]))
      )
    )
  )
}

# --- svg helpers ------------------------------------------------------------------

esc <- function(x) {
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  gsub(">", "&gt;", x, fixed = TRUE)
}

svg_text <- function(x, y, s, size, fill, weight = 400, anchor = "start", extra = "") {
  sprintf(
    "<text x=\"%.1f\" y=\"%.1f\" font-size=\"%s\" font-weight=\"%s\" fill=\"%s\" text-anchor=\"%s\"%s>%s</text>",
    x, y, size, weight, fill, anchor, extra, s
  )
}

wrap <- function(s, width) strwrap(s, width = width)

# rough text width in px for the sans fallback
text_w <- function(s, size) nchar(s) * size * 0.53

# --- the figure ---------------------------------------------------------------------

readme_figure <- function(path = "man/figures/README-workflow.svg") {
  f <- readme_facts()
  cards <- readme_cards(f)

  W <- 1600
  H <- 1000
  x0 <- 40
  gap <- 26
  cw <- (W - 2 * x0 - 4 * gap) / 5
  top <- 168
  ch <- 700
  ink <- "#e8ecf4"
  muted <- "#8a93a8"
  dim <- "#5d667c"

  out <- character(0)
  add <- function(...) out <<- c(out, ...)

  add(
    sprintf("<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 %d %d\" width=\"%d\" height=\"%d\" font-family=\"Inter, 'Segoe UI', Helvetica, Arial, sans-serif\">", W, H, W, H),
    "<defs>",
    "<linearGradient id=\"bg\" x1=\"0\" y1=\"0\" x2=\"1\" y2=\"1\"><stop offset=\"0\" stop-color=\"#0b1222\"/><stop offset=\"1\" stop-color=\"#070b16\"/></linearGradient>",
    "<linearGradient id=\"hero\" x1=\"0\" y1=\"0\" x2=\"0\" y2=\"1\"><stop offset=\"0\" stop-color=\"#0f3b3a\"/><stop offset=\"1\" stop-color=\"#0c1a26\"/></linearGradient>",
    "<radialGradient id=\"glow\" cx=\"0.5\" cy=\"0.5\" r=\"0.5\"><stop offset=\"0\" stop-color=\"#2dd4bf\" stop-opacity=\"0.35\"/><stop offset=\"1\" stop-color=\"#2dd4bf\" stop-opacity=\"0\"/></radialGradient>",
    "</defs>",
    sprintf("<rect width=\"%d\" height=\"%d\" rx=\"24\" fill=\"url(#bg)\"/>", W, H),
    sprintf("<circle cx=\"%.0f\" cy=\"%.0f\" r=\"420\" fill=\"url(#glow)\"/>", x0 + 2.5 * cw + 2 * gap, top + 200)
  )

  # header
  add(
    sprintf("<text x=\"%d\" y=\"86\" font-size=\"52\" font-weight=\"800\" fill=\"%s\" letter-spacing=\"-1\">methylCIPHER<tspan fill=\"#2dd4bf\">v2</tspan></text>", x0, ink),
    svg_text(x0, 126, "Trustworthy clock calculation: the right clock, audited data, results that make sense, all on the record", 22, muted)
  )
  all_items <- unlist(lapply(cards, `[[`, "items"), recursive = FALSE)
  n_ok <- sum(vapply(all_items, `[[`, logical(1L), "ok"))
  add(
    svg_text(W - x0, 74, sprintf("%d of %d features available", n_ok, length(all_items)), 18, ink, 600, "end"),
    sprintf("<rect x=\"%d\" y=\"88\" width=\"260\" height=\"8\" rx=\"4\" fill=\"#1c2436\"/>", W - x0 - 260),
    sprintf("<rect x=\"%d\" y=\"88\" width=\"%.1f\" height=\"8\" rx=\"4\" fill=\"#2dd4bf\"/>", W - x0 - 260, 260 * n_ok / length(all_items))
  )

  for (i in seq_along(cards)) {
    cd <- cards[[i]]
    col <- STEP_COLS[[i]]
    cx <- x0 + (i - 1) * (cw + gap)
    hero <- cd[["step"]] == "SCORE"

    add(sprintf(
      "<rect x=\"%.1f\" y=\"%d\" width=\"%.1f\" height=\"%d\" rx=\"18\" fill=\"%s\" stroke=\"%s\" stroke-width=\"%s\" stroke-opacity=\"%s\"/>",
      cx, top, cw, ch, if (hero) "url(#hero)" else "#111a2c", if (hero) col else "#ffffff", if (hero) 2.5 else 1, if (hero) 1 else 0.08
    ))
    add(sprintf("<rect x=\"%.1f\" y=\"%d\" width=\"%.1f\" height=\"5\" rx=\"2.5\" fill=\"%s\"/>", cx + 18, top - 2, cw - 36, col))
    add(
      sprintf("<circle cx=\"%.1f\" cy=\"%d\" r=\"16\" fill=\"none\" stroke=\"%s\" stroke-width=\"2\"/>", cx + 38, top + 46, col),
      svg_text(cx + 38, top + 52, i, 17, col, 700, "middle"),
      svg_text(cx + 64, top + 52, cd[["step"]], 16, col, 700, extra = " letter-spacing=\"3\"")
    )
    if (i < 5) {
      ax <- cx + cw + gap / 2
      add(sprintf("<path d=\"M%.1f %d l9 13 l-9 13\" fill=\"none\" stroke=\"#5d667c\" stroke-width=\"3\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>", ax - 4, top + ch / 2 - 13))
    }

    y <- top + 106
    if (hero) {
      y <- score_card(add, f, cx, cw, top, col, ink, muted, dim, cd[["tagline"]])
    } else {
      add(svg_text(cx + 26, y, esc(cd[["heading"]]), 27, ink, 700))
      add(svg_text(cx + 26, y + 28, esc(cd[["tagline"]]), 16, col, 600, extra = " font-style=\"italic\""))
      y <- y + 70
      for (it in cd[["items"]]) {
        y <- draw_item(add, it, cx, cw, y, col, ink, dim)
      }
    }

    # progress pill
    ok <- vapply(cd[["items"]], `[[`, logical(1L), "ok")
    if (length(ok)) {
      py <- top + ch - 64
      add(
        sprintf("<rect x=\"%.1f\" y=\"%.1f\" width=\"%.1f\" height=\"42\" rx=\"21\" fill=\"%s\" fill-opacity=\"0.10\" stroke=\"%s\" stroke-opacity=\"0.55\"/>", cx + 18, py, cw - 36, col, col),
        if (any(ok)) {
          sprintf("<rect x=\"%.1f\" y=\"%.1f\" width=\"%.1f\" height=\"42\" rx=\"21\" fill=\"%s\" fill-opacity=\"0.22\"/>", cx + 18, py, max(42, (cw - 36) * mean(ok)), col)
        },
        svg_text(cx + cw / 2, py + 27, sprintf("%d of %d ready", sum(ok), length(ok)), 16, ink, 700, "middle")
      )
      if (all(ok)) {
        add(sprintf("<path d=\"M%.1f %.1f l6 6 l11 -12\" fill=\"none\" stroke=\"%s\" stroke-width=\"3\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>", cx + 40, py + 21, col))
      }
    }
  }

  # legend and stamp
  ly <- top + ch + 62
  add(
    sprintf("<circle cx=\"%d\" cy=\"%d\" r=\"7\" fill=\"%s\"/>", x0 + 8, ly - 5, ink),
    svg_text(x0 + 24, ly, "Available in this version", 16, muted),
    sprintf("<circle cx=\"%d\" cy=\"%d\" r=\"6\" fill=\"none\" stroke=\"%s\" stroke-width=\"2\"/>", x0 + 248, ly - 5, muted),
    svg_text(x0 + 264, ly, "In development", 16, muted),
    svg_text(x0 + 420, ly, "a/b = clocks that carry the field", 16, dim),
    svg_text(W - x0, ly, sprintf("Generated from methylCIPHERv2 %s on %s", f[["version"]], format(Sys.Date())), 16, dim, anchor = "end")
  )
  add("</svg>")

  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  writeLines(out, path)
  invisible(path)
}

# one status line: a dot, the wrapped label, and the count when there is one
draw_item <- function(add, it, cx, cw, y, col, ink, dim, size = 17, width = 27) {
  # leave room on the right for a count
  lines <- wrap(esc(it[["label"]]), if (is.null(it[["count"]])) width else width - 6)
  lh <- round(size * 1.3)
  if (it[["ok"]]) {
    add(sprintf("<circle cx=\"%.1f\" cy=\"%.1f\" r=\"6.5\" fill=\"%s\"/>", cx + 32, y - 6, col))
  } else {
    add(sprintf("<circle cx=\"%.1f\" cy=\"%.1f\" r=\"5.5\" fill=\"none\" stroke=\"%s\" stroke-width=\"2\"/>", cx + 32, y - 6, col))
  }
  fill <- if (it[["ok"]]) ink else "#7d869b"
  for (k in seq_along(lines)) {
    add(svg_text(cx + 50, y + (k - 1) * lh, lines[[k]], size, fill))
  }
  if (!is.null(it[["count"]])) {
    add(svg_text(cx + cw - 22, y, it[["count"]], 14, if (it[["ok"]]) col else "#7d869b", 600, "end",
                 extra = " font-variant-numeric=\"tabular-nums\""))
  }
  y + length(lines) * lh + round(size * 0.7)
}

# the middle card: the clock count, the category chips, and the verification
score_card <- function(add, f, cx, cw, top, col, ink, muted, dim, tagline) {
  mid <- cx + cw / 2
  add(
    svg_text(mid, top + 186, f[["n_clocks"]], 96, "#f4fffd", 800, "middle", extra = " letter-spacing=\"-4\""),
    svg_text(mid, top + 224, "epigenetic clocks", 26, col, 700, "middle"),
    svg_text(mid, top + 254, sprintf("<tspan fill=\"%s\" font-weight=\"700\">%d</tspan> clock groups", ink, f[["n_groups"]]), 19, muted, 400, "middle"),
    svg_text(mid, top + 284, esc(tagline), 16, col, 600, "middle", extra = " font-style=\"italic\"")
  )

  # chips: every planned category, plus any shipped tag not in the plan
  tags <- f[["tags"]]
  extra <- setdiff(names(tags), CATEGORIES)
  chips <- c(CATEGORIES, stats::setNames(extra, tools::toTitleCase(gsub("_", " ", extra))))
  pal <- c("#7fb2ff", "#ff8a7a", "#ffb86b", "#e7ecf5", "#6fe0b3", "#b9a6ff", "#d6a76c", "#ff8fc4", "#ffd166", "#9fb4ff", "#9be38f")
  x <- cx + 18
  y <- top + 302
  rowh <- 26
  for (k in seq_along(chips)) {
    live <- chips[[k]] %in% names(tags)
    label <- names(chips)[[k]]
    if (live) label <- sprintf("%s %d", label, length(tags[[chips[[k]]]]))
    w <- text_w(label, 12) + 18
    if (x + w > cx + cw - 18) {
      x <- cx + 18
      y <- y + rowh + 7
    }
    c1 <- pal[[(k - 1) %% length(pal) + 1L]]
    if (live) {
      add(sprintf("<rect x=\"%.1f\" y=\"%.1f\" width=\"%.1f\" height=\"%d\" rx=\"13\" fill=\"%s\" fill-opacity=\"0.18\" stroke=\"%s\" stroke-opacity=\"0.7\"/>", x, y, w, rowh, c1, c1))
      add(svg_text(x + w / 2, y + 17.5, esc(label), 12, c1, 700, "middle"))
    } else {
      add(sprintf("<rect x=\"%.1f\" y=\"%.1f\" width=\"%.1f\" height=\"%d\" rx=\"13\" fill=\"none\" stroke=\"%s\" stroke-opacity=\"0.35\" stroke-dasharray=\"4 4\"/>", x, y, w, rowh, c1))
      add(svg_text(x + w / 2, y + 17.5, esc(label), 12, "#6b7488", 500, "middle"))
    }
    x <- x + w + 5
  }

  y <- y + rowh + 30
  add(sprintf("<line x1=\"%.1f\" x2=\"%.1f\" y1=\"%.1f\" y2=\"%.1f\" stroke=\"%s\" stroke-opacity=\"0.35\"/>", cx + 40, cx + cw - 40, y - 16, y - 16, col))
  add(svg_text(mid, y + 8, "CHECKED AGAINST REFERENCES", 14, "#fbbf24", 700, "middle", extra = " letter-spacing=\"1.5\""))
  add(svg_text(mid, y + 30, "to 1e-10 relative, on two cohorts", 14, ink, 400, "middle"))
  o <- f[["oracle"]]
  rows <- list(
    item(sprintf("%d models vs authors' code", o[["author_code"]]), o[["author_code"]] > 0),
    item(sprintf("%d models vs frozen outputs", o[["frozen_reference"]]), o[["frozen_reference"]] > 0),
    item(sprintf("%d models vs a web calculator", o[["horvath_online"]]), o[["horvath_online"]] == 0)
  )
  y <- y + 58
  for (it in rows) {
    y <- draw_item(add, it, cx, cw, y, col, ink, dim, size = 15, width = 30)
  }
  y
}

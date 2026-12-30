# One function per figure. Each takes saved results and returns a ggplot.

coverage_axis <- function(...) {
  scale_x_continuous(limits = c(0, 1), breaks = seq(0, 1, 0.25),
                     labels = \(x) paste0(100 * x, "%"), ...)
}

# Figure 1: actual coverage and equal-chance claimed coverage, one row per model
fig_claim_vs_found <- function(estimates) {
  d <- estimates |>
    filter(estimator == "equal_catch") |>
    mutate(model = factor(model, rev(unique(model))))
  top <- d[d$model == levels(d$model)[nlevels(d$model)], ]
  ggplot(d, aes(y = model)) +
    geom_segment(aes(x = actual_coverage, xend = claimed_coverage, yend = model),
                 colour = MUTED, linewidth = 1) +
    geom_point(aes(x = actual_coverage), shape = 16, size = 3.5, colour = INK) +
    geom_point(aes(x = claimed_coverage), shape = 17, size = 3.5, colour = ACCENT) +
    geom_text(aes(x = actual_coverage, label = pct(actual_coverage)), hjust = 1.35, size = LABEL_SIZE) +
    geom_text(aes(x = claimed_coverage, label = pct(claimed_coverage)), vjust = -1.2,
              size = LABEL_SIZE, colour = ACCENT) +
    annotate("text", x = top$actual_coverage, y = nlevels(d$model) + 0.55,
             label = "Actually found", size = LABEL_SIZE, fontface = "bold", colour = INK) +
    annotate("text", x = top$claimed_coverage, y = nlevels(d$model) + 0.55,
             label = "Claimed", size = LABEL_SIZE, fontface = "bold", colour = ACCENT, hjust = 0.8) +
    coverage_axis() +
    scale_y_discrete(expand = expansion(add = c(0.4, 0.9))) +
    labs(x = "Share of all planted flaws", y = NULL)
}

# Figure 2: estimated totals and intervals, one panel per method
fig_methods <- function(estimates, true_total, x_max = 700) {
  d <- estimates |>
    mutate(model = factor(model, rev(unique(model))),
           method = factor(METHOD_LABELS[estimator], METHOD_LABELS),
           end = ifelse(no_upper_limit, x_max, hi))
  ggplot(d, aes(y = model)) +
    geom_vline(xintercept = true_total, linetype = "dashed", colour = INK) +
    geom_segment(data = filter(d, !no_upper_limit), aes(x = lo, xend = end, yend = model),
                 colour = ACCENT, linewidth = 1.2) +
    geom_segment(data = filter(d, no_upper_limit), aes(x = lo, xend = end, yend = model),
                 colour = ACCENT, linewidth = 1.2,
                 arrow = arrow(length = unit(0.22, "cm"), type = "open")) +
    geom_point(aes(x = N_hat), size = 3, colour = INK) +
    geom_text(aes(x = N_hat, label = num(N_hat)), vjust = -0.8, size = LABEL_SIZE) +
    facet_wrap(~method, ncol = 1) +
    scale_x_continuous(limits = c(200, x_max), breaks = c(200, 300, 400, true_total, 600, 700)) +
    scale_y_discrete(expand = expansion(add = c(0.5, 0.8))) +
    labs(x = paste0("Estimated total flaws (dashed line: the true ", true_total, ")"), y = NULL)
}

# Figure 3: four models that fit equally well, four different totals
fig_same_fit <- function(variants, true_total) {
  d <- variants |> mutate(model = factor(model, rev(unique(model))),
                          variant = factor(variant, unique(variant)))
  ggplot(d, aes(x = total, y = model)) +
    geom_vline(xintercept = true_total, linetype = "dashed", colour = INK) +
    geom_line(aes(group = model), colour = MUTED) +
    geom_point(aes(shape = variant), size = 3.5, colour = ACCENT, stroke = 1.2) +
    geom_text(aes(label = num(total), vjust = ifelse(variant == "Poisson2", 2.1, -1.1),
                  hjust = ifelse(total > true_total, 0.1, 0.5)), size = LABEL_SIZE) +
    scale_shape_manual(values = c(16, 2, 15, 4)) +
    scale_x_continuous(limits = c(200, 560)) +
    scale_y_discrete(expand = expansion(add = c(0.4, 0.8))) +
    labs(x = paste0("Estimated total flaws (dashed line: the true ", true_total, ")"),
         y = NULL, shape = NULL)
}

# Figure 4: chance that a planted check passes, against true coverage
fig_pass_curve <- function(curve, target) {
  d <- curve |> mutate(size = factor(paste(planted, "planted")))
  d$size <- reorder(d$size, d$planted)
  # Label each curve where it crosses a different height, so labels do not collide
  heights <- c(0.25, 0.5, 0.75)
  labels <- purrr::map(seq_along(levels(d$size)), \(i) {
    z <- d[d$size == levels(d$size)[i], ]
    z[which.min(abs(z$p_pass - heights[i])), ]
  }) |>
    purrr::list_rbind()
  ggplot(d, aes(truth, p_pass, linetype = size)) +
    geom_vline(xintercept = target, colour = MUTED) +
    geom_line(linewidth = 1, colour = ACCENT) +
    geom_label(data = labels, aes(label = size), size = LABEL_SIZE, linewidth = 0, colour = INK) +
    annotate("text", x = target, y = 1.05, label = paste(pct(target), "target"), hjust = 1.1, size = LABEL_SIZE) +
    scale_linetype_manual(values = c("dotted", "dashed", "solid"), guide = "none") +
    coverage_axis() +
    scale_y_continuous(labels = \(x) paste0(100 * x, "%"), limits = c(0, 1.08),
                       breaks = seq(0, 1, 0.25)) +
    labs(x = "True share of flaws the audit finds", y = "Chance of passing")
}

# Figure 5: how far claimed coverage exceeds actual coverage in the simulation
fig_simulation <- function(sim) {
  d <- sim |>
    tidyr::pivot_longer(c(overstate_equal, overstate_chao), names_to = "method", values_to = "gap") |>
    mutate(method = factor(method, c("overstate_equal", "overstate_chao"),
                           c("Equal chance", "Chao")),
           runs = factor(paste(runs, "runs"), paste(sort(unique(runs)), "runs")))
  ggplot(d, aes(factor(spread), factor(paste0(100 * blind, "%"), unique(paste0(100 * blind, "%"))))) +
    geom_tile(aes(fill = gap), colour = "white") +
    geom_text(aes(label = num(100 * pmax(gap, 0)), colour = gap > 0.25), size = LABEL_SIZE) +
    facet_grid(method ~ runs) +
    scale_fill_gradient(low = "white", high = ACCENT, limits = c(0, 0.5),
                        oob = scales::squish, labels = \(x) 100 * x) +
    scale_colour_manual(values = c(`TRUE` = "white", `FALSE` = INK), guide = "none") +
    labs(x = "Spread in how hard flaws are to find", y = "Share that can never be found",
         fill = "Overstatement (points)") +
    theme(panel.grid = element_blank(), legend.key.width = unit(1.6, "cm"),
          legend.title.position = "top")
}

# Run from this directory: Rscript --vanilla analyze_pairs.R NEW_OUTPUT_DIR
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L || file.exists(args[1])) stop("Supply one new output directory.")
x <- read.csv("design_counts.csv", stringsAsFactors = FALSE)
measures <- c("actions", "edges", "human_gates", "owner_unspecified")
stopifnot(!anyNA(x), !anyDuplicated(x[c("case", "stage")]),
          all(x$stage %in% c("before", "after")), all(x[measures] >= 0),
          all(x$human_gates <= x$actions), all(x$owner_unspecified <= x$actions))
a <- subset(x, stage == "before")
b <- subset(x, stage == "after")
stopifnot(setequal(a$case, b$case), nrow(a) == 46L)
b <- b[match(a$case, b$case), ]
delta <- b[measures] - a[measures]
totals <- data.frame(metric = measures, before = colSums(a[measures]),
                     after = colSums(b[measures]), median_change = sapply(delta, median),
                     fewer = colSums(delta < 0), same = colSums(delta == 0),
                     more = colSums(delta > 0))
joint <- with(delta, sum(actions > 0 & human_gates < 0))
stopifnot(joint == 42L, sum(delta$human_gates > 0) == 2L,
          sum(x$owner_unspecified) == 1604L, sum(x$actions) == 1658L)
print(totals)
cat("More actions and fewer gate flags:", joint, "of", nrow(delta), "pairs\n")
stopifnot(dir.create(args[1]))
write.csv(totals, file.path(args[1], "totals.csv"), row.names = FALSE)
write.csv(data.frame(case = a$case, delta), file.path(args[1], "changes.csv"), row.names = FALSE)
pdf(file.path(args[1], "gate_changes.pdf"), width = 7, height = 8)
i <- order(delta$human_gates, a$case)
par(mar = c(4, 5, 3, 1), las = 1)
plot(delta$human_gates[i], seq_along(i), type = "n", yaxt = "n", ylab = "",
     xlab = "Change in human-gate flags (after minus before)",
     main = "Paired illustrative workflow designs")
axis(2, at = seq_along(i), labels = a$case[i], cex.axis = 0.7)
abline(v = 0, col = "grey50")
segments(0, seq_along(i), delta$human_gates[i], seq_along(i), col = "grey65")
points(delta$human_gates[i], seq_along(i), pch = 16, col = "#15536A")
invisible(dev.off())

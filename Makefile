.PHONY: audit test sepri test-sepri lint check

audit:
	Rscript --vanilla scripts/audit_tables.R

test:
	Rscript --vanilla tests/test_audit_tables.R
	Rscript --vanilla tests/test_sepri.R

sepri:
	Rscript --vanilla scripts/sepri_analysis.R

test-sepri:
	Rscript --vanilla tests/test_sepri.R

lint:
	Rscript --vanilla -e 'x <- c(lintr::lint_dir("scripts"), lintr::lint_dir("tests")); print(x); stopifnot(length(x) == 0L)'

check: audit test lint

# remember.you tasks. Run `just` to list them.

lint_tools := env("LINT_TOOLS_DIRECTORY", env("HOME") / "d-git/d-site/tools/lint")
core := "emacs --batch -Q -L . -l remember-you.el"

# Check the data: every record against the shapes table and the rules.
data:
    {{core}} -f remember-you-batch-check

# Write build/records.json and build/graph.json from the data.
export:
    {{core}} -f remember-you-batch-export

# Print every data file with one key per line (records with comments are left alone).
format:
    #!/usr/bin/env bash
    set -euo pipefail
    for file in data/*.eld; do
        {{core}} --eval "(let ((make-backup-files nil)) (find-file \"$file\") (remember-you-format-buffer) (save-buffer))"
    done

# Run every test.
test:
    emacs --batch -Q -L . -l ert \
        $(find test -name '*-test.el' -printf '-l %p ') \
        -f ert-run-tests-batch-and-exit

# Byte-compile with warnings as errors, checkdoc, relint, check the data, then test.
# package-lint joins once the project has a public URL for its header.
check: && data test
    #!/usr/bin/env bash
    set -euo pipefail
    trap 'rm -f *.elc test/*.elc' EXIT
    emacs --batch -Q -L . --eval '(setq byte-compile-error-on-warn t)' \
        -f batch-byte-compile remember-you.el test/remember-you-test.el
    checkdoc=$(emacs --batch -Q --eval "(checkdoc-file \"remember-you.el\")" 2>&1)
    [ -z "$checkdoc" ] || { echo "$checkdoc"; exit 1; }
    emacs --batch -Q -l {{lint_tools}}/xr.el -l {{lint_tools}}/relint.el \
        -f relint-batch remember-you.el

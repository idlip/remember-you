# remember.you tasks. Run `just` to list them.

public := "public"
port := "7777"
denden := env("DENDEN_DIRECTORY", env("HOME") / "d-git/d-site/denden")
lint_tools := env("LINT_TOOLS_DIRECTORY", env("HOME") / "d-git/d-site/tools/lint")
core := "emacs --batch -Q -L . -l remember-you.el"
site := "emacs --batch -Q -L " + denden + " -L . -l remember-you-site.el"

# Check the data: every record against the shapes table and the rules.
data:
    {{core}} -f remember-you-batch-check

# Write build/records.json and build/graph.json from the data.
export:
    {{core}} -f remember-you-batch-export

# Build the release site (accepted entries, verified claims) into public/.
build:
    {{site}} -f remember-you-site-batch-build

# Build with candidate entries and proposed claims, at a local address. Serve it with `just web`.
preview:
    DENDEN_PREVIEW_BASE_URL=http://localhost:{{port}}/ {{site}} \
        --eval '(setq remember-you-site-drafts t)' -f remember-you-site-batch-build

# Rebuild the preview on every change.
dev:
    #!/usr/bin/env bash
    set -euo pipefail
    watch=(--watch data --watch site --watch remember-you.el --watch remember-you-site.el
           --debounce 500ms -- just preview)
    if command -v watchexec >/dev/null; then
        watchexec "${watch[@]}"
    else
        nix run nixpkgs#watchexec -- "${watch[@]}"
    fi

# Serve public/ at http://localhost:7777, on this machine only. Run it in its own terminal.
web:
    #!/usr/bin/env bash
    set -euo pipefail
    if command -v static-web-server >/dev/null; then
        static-web-server --host 127.0.0.1 --root {{public}} --port {{port}} --cache-control-headers false
    else
        nix run nixpkgs#static-web-server -- --host 127.0.0.1 --root {{public}} --port {{port}} --cache-control-headers false
    fi

# Print every data file with one key per line (records with comments are left alone).
format:
    #!/usr/bin/env bash
    set -euo pipefail
    for file in data/*.eld; do
        {{core}} --eval "(let ((make-backup-files nil)) (find-file \"$file\") (remember-you-format-buffer) (save-buffer))"
    done

# Run every test.
test:
    emacs --batch -Q -L {{denden}} -L . -l ert \
        $(find test -name '*-test.el' -printf '-l %p ') \
        -f ert-run-tests-batch-and-exit

# Byte-compile with warnings as errors, checkdoc, relint, check the data, then test.
# package-lint joins once the project has a public URL for its header.
check: && data test
    #!/usr/bin/env bash
    set -euo pipefail
    trap 'rm -f *.elc test/*.elc' EXIT
    emacs --batch -Q -L {{denden}} -L . --eval '(setq byte-compile-error-on-warn t)' \
        -f batch-byte-compile remember-you.el remember-you-site.el test/remember-you-test.el test/remember-you-site-test.el
    for file in remember-you.el remember-you-site.el; do
        checkdoc=$(emacs --batch -Q --eval "(checkdoc-file \"$file\")" 2>&1)
        [ -z "$checkdoc" ] || { echo "$checkdoc"; exit 1; }
    done
    emacs --batch -Q -l {{lint_tools}}/xr.el -l {{lint_tools}}/relint.el \
        -f relint-batch remember-you.el remember-you-site.el

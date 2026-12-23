# remember.you tasks. Run `just` to list them.

public := "public"
port := "7777"
remote := env("DEPLOY_REMOTE", "idlip")
denden := env("DENDEN_DIRECTORY", env("HOME") / "d-git/d-site/denden")
lint_tools := env("LINT_TOOLS_DIRECTORY", env("HOME") / "d-git/d-site/tools/lint")
core := "emacs --batch -Q -L . -l remember-you.el"
site := "emacs --batch -Q -L " + denden + " -L . -l remember-you-site.el"

# Check the data: every record against the shapes table and the rules.
data:
    {{ core }} -f remember-you-batch-check

# Write build/records.json and build/graph.json from the data.
export:
    {{ core }} -f remember-you-batch-export

# Build the release site (accepted entries, verified claims) into public/.
build:
    {{ site }} -f remember-you-site-batch-build

# Build the release site, then publish public/ on the gh-pages branch, which GitHub Pages serves.
deploy: build
    #!/usr/bin/env bash
    set -euo pipefail
    worktree=.gh-pages-worktree
    if [ ! -d "$worktree" ]; then
        git fetch {{ remote }} gh-pages 2>/dev/null || true
        if git rev-parse --verify --quiet gh-pages >/dev/null; then
            git worktree add "$worktree" gh-pages
        elif git rev-parse --verify --quiet {{ remote }}/gh-pages >/dev/null; then
            git worktree add -b gh-pages "$worktree" {{ remote }}/gh-pages
        else
            git worktree add --orphan -b gh-pages "$worktree"
        fi
    fi
    # Exclude .git, not .git/: in a worktree, .git is a file.
    rsync -a --delete --exclude .git {{ public }}/ "$worktree"/
    cp CNAME "$worktree"/CNAME
    # GitHub Pages serves the files as they are, with no Jekyll step.
    touch "$worktree"/.nojekyll
    cd "$worktree"
    git add -A
    if git diff --cached --quiet; then
        echo "deploy: nothing changed"
    else
        git commit -m "deploy $(date -u +%Y-%m-%dT%H:%M:%SZ)"
        git push {{ remote }} gh-pages --force
    fi

# Build with candidate entries and proposed claims, at a local address. Serve it with `just web`.
preview:
    DENDEN_PREVIEW_BASE_URL=http://localhost:{{ port }}/ {{ site }} \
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
        static-web-server --host 127.0.0.1 --root {{ public }} --port {{ port }} --cache-control-headers false
    else
        nix run nixpkgs#static-web-server -- --host 127.0.0.1 --root {{ public }} --port {{ port }} --cache-control-headers false
    fi

# Format every file with treefmt: style sheets, the justfile and the data (see treefmt.toml).
format:
    #!/usr/bin/env bash
    set -euo pipefail
    if command -v treefmt >/dev/null; then
        treefmt
    else
        nix run nixpkgs#treefmt --
    fi

# Run every test.
test:
    emacs --batch -Q -L {{ denden }} -L . -l ert \
        $(find test -name '*-test.el' -printf '-l %p ') \
        -f ert-run-tests-batch-and-exit

# Byte-compile with warnings as errors, checkdoc, package-lint, relint, check the data, then test.
# package-lint reads the core only: the site file needs Denden, which no package archive has yet.
check: && data test
    #!/usr/bin/env bash
    set -euo pipefail
    trap 'rm -f *.elc test/*.elc' EXIT
    emacs --batch -Q -L {{ denden }} -L . --eval '(setq byte-compile-error-on-warn t)' \
        -f batch-byte-compile remember-you.el remember-you-site.el test/remember-you-test.el test/remember-you-site-test.el
    for file in remember-you.el remember-you-site.el; do
        checkdoc=$(emacs --batch -Q --eval "(checkdoc-file \"$file\")" 2>&1)
        [ -z "$checkdoc" ] || { echo "$checkdoc"; exit 1; }
    done
    packages=$(mktemp -d)
    emacs --batch -Q --eval "(setq package-user-dir \"$packages\")" -l {{ lint_tools }}/package-lint.el \
        --eval '(setq package-lint-main-file "remember-you.el")' \
        -f package-lint-batch-and-exit remember-you.el
    rm -rf "$packages"
    emacs --batch -Q -l {{ lint_tools }}/xr.el -l {{ lint_tools }}/relint.el \
        -f relint-batch remember-you.el remember-you-site.el

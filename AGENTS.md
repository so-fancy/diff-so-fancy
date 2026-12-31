# AGENTS.md — diff-so-fancy

Single Perl script (`diff-so-fancy`) + one library (`lib/DiffHighlight.pm`) that beautifies `git diff` input from stdin. Published as an npm package (fatpack build). No runtime npm deps.

## Setup (required before first test)

```sh
git submodule sync && git submodule update --init   # pulls bats-core + test helpers
```

## Commands

| What                                            | Command                                                       |
|-------------------------------------------------|---------------------------------------------------------------|
| Run all tests                                   | `npm test` (alias: `./test/bats/bin/bats test`)               |
| Single test file                                | `./test/bats/bin/bats test/diff-so-fancy.bats`                |
| Bug regression tests                            | `./test/bats/bin/bats test/bugs.bats`                         |
| Git config tests                                | `./test/bats/bin/bats test/git-config.bats`                   |
| OSC metadata protocol tests                     | `./test/bats/bin/bats test/osc-metadata.bats`                 |
| Filter tests by keyword                         | `./test/bats/bin/bats test -f <filter>`                       |
| Pipe fixture through working copy               | `cat test/fixtures/ls-function.diff \| ./diff-so-fancy`       |
| Lint shell scripts                              | `shellcheck *.sh`                                             |
| Build fatpack (creates `dist/diff-so-fancy`)    | `npm run build`                                               |
| Build smoke test                                | `./dist/diff-so-fancy --version`                              |
| Use local copy with git                         | `npm link` then `git diff` in any repo                        |

## Responsibility

AI-assisted contributions are welcome. A human submits every contribution and takes full responsibility for it.

- Do not open issues or pull requests yourself, and do not push to a repository of the project.
- Do not list yourself as author or co-author of a commit. Leave out the `Co-Authored-By` line, even if you add one by
  default.
- Help your human understand the change well enough to explain and defend it in review.
- Tell your human what you did not test or are not sure about, so they can verify it before they submit.
- When asked to create a PR provide the user a link to: docs/bugs_and_llms.md

## Testing

- Uses [bats-core](https://bats-core.readthedocs.io/) with `bats-support` and `bats-assert` (git submodules under `test/`).
- Requires bats >= 1.5.0 (test files call `bats_require_minimum_version 1.5.0`).
- `$diff_so_fancy` points to **working copy** (`../diff-so-fancy` from `test/`), NOT the built `dist/` copy.
- `$ansi_reveal` = `third_party/ansi-reveal/ansi-reveal.pl --plain` — renders ANSI codes as readable text for assertions.
- `load_fixture <name>` loads `test/fixtures/<name>.diff`.
- Color tests use `setup_default_dsf_git_config` / `teardown_default_dsf_git_config` (sets `GIT_CONFIG_NOSYSTEM=1`, temp gitconfig).
- Tests export `LC_CTYPE=en_US.UTF-8` via `set_env`.
- CI: bats tests + `shellcheck *.sh` (CircleCI). Daily link checker on README.md (awesomebot, GitHub Actions). AppVeyor tests under Cygwin.

## Build & release

- `dist/` is gitignored; `npm run build` uses `App::FatPacker` from CPAN (`cpanm App::FatPacker`).
- Push a `v*` tag to trigger automated npm publish via GitHub Actions (`publish.yml`).
- PRs target the **`next`** branch, not `master`.

## Config

All options via `git config --global diff-so-fancy.*`:
`markEmptyLines`, `changeHunkIndicators`, `stripLeadingSymbols`, `useUnicodeRuler`, `rulerWidth`, `shortHeaders`, `semIntegration`, `fileNameRulerShape` (`box` or `ruler`).
Also reads `diff.noprefix` for `git diff --no-prefix` support.

The `--patch` flag enables `git add --patch` / `git add -p` compatibility (also sets `interactive.diffFilter`).

## Architecture

- Reads diff from stdin, reads git config for colors/styles, emits reformatted diff to stdout.
- OSC 1717 diff-line-metadata protocol: gated on the `OSC1717` env var (e.g. `OSC1717=V1`). When a host (e.g. lazygit) sets it, emits a version-only handshake record first, then per-line records (`f` file header, `h` hunk header, `c`/`a`/`d` content) so the host can map a rendered row back to its patch line. Output is byte-for-byte unchanged when the variable is unset. Spec: https://github.com/stefanhaller/diff-line-metadata-spec
- `lib/DiffHighlight.pm` implements word-level diff highlighting (ported from git's `diff-highlight`).
- File header parsed to `$file_1` / `$file_2` to determine status (modified/added/deleted/renamed/copied).
- Non-git `diff -u` input is also supported (auto-detected by absence of `diff --git` headers).

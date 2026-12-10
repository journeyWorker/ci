# Changelog

## v1.3.0 - 2026-12-11

### Added

- `rust.yml` input `mise` (boolean, default false). With true, `jdx/mise-action` (pinned to v5.6.0, cache as in `ts.yml`)
  installs everything in the `mise.toml` of `working-directory` after checkout and before Rust is set up, so a caller
  whose tests need system tools (canon's DuckDB CLI) runs them in the shared nextest step instead of a second test job
  (#8).
- The `rust fixture` self-test sets `mise: true`; `fixtures/rust/mise.toml` installs `just`, and a fixture test runs it.

## v1.2.2 - 2026-12-10

### Fixed

- The reusable workflows call their own actions as `monotide-haus/ci/actions/…` (same pinned SHA). The repository moved
  from `journeyWorker/ci` to `monotide-haus/ci`, and GitHub does not follow the move for `uses:`: every caller failed with
  "Repository not found: journeyWorker/ci". The policy script, the Renovate preset, the README and the fixtures name the
  new owner too. Callers pin the v1.2.2 SHA.

## v1.2.1 - 2026-12-10

### Fixed

- `ts.yml`: the `jdx/mise-action` step gets `cache: ${{ inputs.cache == 'github' }}`. mise-action caches by default, so
  a self-hosted runner with `cache: node` used the GitHub Actions cache; now only `cache: github` does.

## v1.2.0 - 2026-12-10

### Added

- `ts.yml` inputs, all optional; the defaults keep the current behavior:
  - `mise` (boolean, default false). With true, `jdx/mise-action` (pinned to v5.6.0) installs everything in the
    `mise.toml` of `working-directory` after checkout and before bun is set up.
  - `fetch-depth` (number, default 1), passed to `actions/checkout`. 0 fetches the full history.
  - `after-check` (string, default empty). Newline-separated commands run after `bun run check` in one step
    (`bash -euo pipefail`). Skipped when the tree was already tested and when empty.
  - `failure-artifact` (string, default empty). A path glob uploaded with `actions/upload-artifact` (v7.0.2) as
    `ts-failure-<working directory>-<run attempt>` (`/` and `.` become `-`) for 7 days when the job fails. The glob is resolved from the repository root; no matching file is not an error.
- Fixture `fixtures/ts-inputs` and the self-test job `ts fixture, inputs` for `mise`, `fetch-depth` and `after-check`.
  `failure-artifact` is passed there but its upload is not self-tested.

## v1.1.1 - 2026-12-10

### Added

- `ignorePaths` in `renovate/default.json`: the `config:recommended` defaults (`**/node_modules/**`,
  `**/bower_components/**`, `**/vendor/**`, `**/examples/**`, `**/__tests__/**`, `**/test/**`, `**/tests/**`,
  `**/__fixtures__/**`) plus `**/vendors/**`, so Renovate does not scan a `vendors/` tree. A repository that sets its
  own `ignorePaths` replaces this list instead of extending it, so it must repeat these entries.

## v1.1.0

### Added

- `sparse-checkout` input (optional string, default empty) on `ts.yml`, `rust.yml`, `flutter.yml` and `swift.yml`.
  Newline-separated gitignore-style patterns, e.g. `/*` and `!/vendors/`. It is passed to every `actions/checkout`
  step with `sparse-checkout-cone-mode: false`; with a value, `actions/checkout` makes the clone partial
  (`blob:none`). Empty keeps the whole-repository checkout. `skip-tested-tree` hashes the commit's git tree object,
  not working files, so it behaves the same with a sparse checkout.
- A step before each checkout removes `.git/info/sparse-checkout` left by an earlier run, so a runner that reuses its
  workspace applies only this run's patterns.

## v1.0.0

- First release: reusable workflows `rust.yml`, `ts.yml`, `flutter.yml`, `swift.yml`, composite actions and the
  Renovate preset.

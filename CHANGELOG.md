# Changelog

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

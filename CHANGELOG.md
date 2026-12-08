# Changelog

## v1.1.0

### Added

- `sparse-checkout` input (optional string, default empty) on `ts.yml`, `rust.yml`, `flutter.yml` and `swift.yml`.
  Newline-separated gitignore-style patterns, e.g. `/*` and `!/vendors/`. It is passed to every `actions/checkout`
  step with `sparse-checkout-cone-mode: false`, and a non-empty value also makes the clone partial
  (`filter: blob:none`). Empty keeps the whole-repository checkout. `skip-tested-tree` hashes the commit's git tree
  object, not working files, so it behaves the same with a sparse checkout.

## v1.0.0

- First release: reusable workflows `rust.yml`, `ts.yml`, `flutter.yml`, `swift.yml`, composite actions and the
  Renovate preset.

# omnizip-testsuite

Language-neutral conformance tests for omnizip implementations: the same
fixture bytes, the same YAML cases, the same expectations for the Ruby
gem, the Rust engine (omnizip-rs via FFI), and any Python or
TypeScript/WASM port. Modeled on `pubid/pubid-testsuite`.

## Layout

- `reference-docs/zip/fixtures/*.zip` — ground-truth archives,
  byte-identical to the reference corpus.
- `tests/zip/*.yaml` — generated cases: `list` (entry names, sizes,
  CRC-32) and `extract` (decoded content SHA-256 per entry).
- `tools/generate.rb` — regenerates from the sibling omnizip checkout
  (`OMNIZIP_GEM_DIR`, default `../omnizip`).

## Case contract

- `id` — `zip.<fixture>.<operation>.<NNNN>`.
- `fixture` / `fixture_sha256` — verify before testing.
- `operation` — `list` or `extract`.
- `expect.entries` (list) — `path`, `path_sha256`, `size`, `crc32`.
- `expect.files` (extract) — `path`, `path_sha256`, `size`, `sha256`.
- `expect.error` — neutral enum: `invalid_signature`, `unsupported_method`,
  `password_required`, `corrupt_data`, `io_error`.

## Regeneration

```sh
OMNIZIP_GEM_DIR=../omnizip ruby tools/generate.rb
ruby tools/validate.rb
```

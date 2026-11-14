# Changelog

## [Unreleased]

## [0.1.0] - 2026-11-15

- Default-deny serving for blobs and representations, with records opting in
  through `active_storage_publicly_accessible?` and
  `active_storage_accessible_to?(user, session:)`.
- `Cache-Control: no-store` on private responses.
- Files embedded in rich text inherit the access of the owning record.
- Direct uploads: `:signed_in` (stamps the uploader, who alone can read the
  blob until it is attached) or `:deny`, with a per-IP rate limit.
- Optional refusal of requests that carry an `Authorization` header.

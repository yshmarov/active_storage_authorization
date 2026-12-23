# Changelog

## [Unreleased]

## [1.0.2] - 2026-12-23

- A refused variant or preview is no longer generated. Rails generated it before
  the access check ran, so the response was a 403 but the file had already been
  downloaded and processed.
- Guards of your own on the representation controllers need the same ordering.
  See "Adding your own guards" in the README.

## [1.0.1] - 2026-12-16

- The direct upload and streaming endpoints of `active_storage_encryption` are
  now guarded when that gem is loaded. Its controllers don't inherit from
  Active Storage's, so `direct_uploads`, `direct_upload_rate_limit` and
  `reject_authorization_header` did not apply to them: anyone could mint a
  direct upload there, even with `:deny`, and name any user as its uploader.
- Costs: an app that let visitors upload directly through that gem now gets a
  403 from it, as it already did from Active Storage's own endpoint.

## [1.0.0] - 2026-12-13

- First stable release, with the same API as 0.1.0. From now on, a breaking
  change comes only in a major version.

## [0.1.0] - 2026-11-15

- Default-deny serving for blobs and representations, with records opting in
  through `active_storage_publicly_accessible?` and
  `active_storage_accessible_to?(user, session:)`.
- `Cache-Control: no-store` on private responses.
- Files embedded in rich text inherit the access of the owning record.
- Direct uploads: `:signed_in` (stamps the uploader, who alone can read the
  blob until it is attached) or `:deny`, with a per-IP rate limit.
- Optional refusal of requests that carry an `Authorization` header.

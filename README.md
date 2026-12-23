# active_storage_authorization

Default-deny file serving for Active Storage.

Out of the box, Rails serves any Active Storage file to anyone who has its URL, and URLs leak: browser history, shared links, emails, logs. This gem flips the default. A file is served only when a record it is attached to says so:

```ruby
class Invoice < ApplicationRecord
  has_one_attached :pdf

  def active_storage_accessible_to?(user, session:)
    user.present? && organization.members.include?(user)
  end
end

class User < ApplicationRecord
  has_one_attached :avatar

  def active_storage_publicly_accessible? = true
end
```

A blob is served when **any** record it's attached to returns true from `active_storage_publicly_accessible?`, or from `active_storage_accessible_to?(current_user, session:)`. Otherwise the response is `403`.

What else it does:

- **Private responses are never cached.** They get `Cache-Control: no-store`, so neither the bytes (proxy mode) nor the signed storage URL (redirect mode) outlive the access check. Public files keep Rails' long-lived public caching.
- **Rich text follows its owner.** A file embedded in Action Text or [Lexxy](https://github.com/basecamp/lexxy) is attached to an `ActionText::RichText` row; it takes the access of the model that owns that rich text.
- **Direct uploads require a signed-in user**, are rate limited per IP, and record who uploaded each blob. Until the form is saved, a direct upload has no attachment, so only its uploader can read it (editors preview uploads immediately). Or turn direct uploads off entirely.
- **Optionally refuses requests that carry an `Authorization` header**, so an API bearer token can never ride on a browser session cookie to reach a file.

Works with Rails 7.2+ and both proxy and redirect serving. If you use [active_storage_encryption](https://github.com/cheddar-me/active_storage_encryption), its direct upload and streaming endpoints follow the same settings, with nothing to configure.

## Install

```ruby
# Gemfile
gem "active_storage_authorization"
```

```ruby
# config/initializers/active_storage_authorization.rb
ActiveStorageAuthorization.configure do |config|
  # Required. Runs inside the Active Storage controller (cookies, session and
  # request are available) and returns the signed-in user or nil. Active Storage
  # controllers don't inherit from your ApplicationController, so resolve the
  # user here the way your authentication does.
  config.current_user = -> { Current.user || Session.find_by(id: cookies.signed[:session_id])&.user }

  # :signed_in (default) or :deny.
  # config.direct_uploads = :deny

  # Per-IP limit on minting direct uploads. nil turns it off. Read at boot.
  # Uses the controller cache store, so it needs a real cache (not :null_store).
  # config.direct_upload_rate_limit = { to: 60, within: 10.minutes }

  # config.reject_authorization_header = true
end
```

Then opt records in. Until a record defines one of the two methods, its files are refused, which is the point, but check your public assets (avatars, logos, banners, Open Graph images) before deploying.

## The record API

| Method | Called with | Return true to |
|---|---|---|
| `active_storage_publicly_accessible?` | nothing | serve to everyone, with public caching |
| `active_storage_accessible_to?(user, session:)` | the result of `config.current_user` (may be nil), and the Rails session | serve to this viewer, uncached |

Define either, both, or neither. `session:` exists for access that isn't tied to a user account, such as an anonymous reporter holding a case key in their session. Use `**` if you don't need it:

```ruby
def active_storage_accessible_to?(user, **) = user == author
```

## Settings

| Setting | Default | |
|---|---|---|
| `current_user` | `-> {}` | Resolves the viewer. With the default, only public files are served. |
| `direct_uploads` | `:signed_in` | `:deny` refuses every direct upload (forms that upload with the record still work). |
| `direct_upload_rate_limit` | `{ to: 60, within: 10.minutes }` | `nil` turns it off. |
| `reject_authorization_header` | `false` | `true` refuses any Active Storage request carrying an `Authorization` header. Leave it off if HTTP basic auth protects a staging site, or every file there becomes a 403. |

## Adding your own guards

`ActiveStorageAuthorization.serving_controllers` lists the four controllers that serve or redirect to blob bytes. Add checks of your own to the same list, for example to hold back files a virus scan hasn't cleared. They run after the access check:

```ruby
module VirusScanGuard
  extend ActiveSupport::Concern

  included do
    before_action -> { head :forbidden if @blob.metadata["scan"] == "pending" }
    before_action :set_representation if private_method_defined?(:set_representation)
  end
end

Rails.application.config.to_prepare do
  ActiveStorageAuthorization.serving_controllers.each { it.include(VirusScanGuard) }
end
```

The second `before_action` matters on the two representation controllers. Rails generates the variant in `set_representation`, and declaring that callback again moves it behind your check. Without it, a refused file is still processed.

## What it does not cover

- **Service URLs you generate yourself.** `blob.url` and `rails_storage_redirect` hand out a signed URL to the storage service; whoever holds that URL can fetch the file until it expires (`config.active_storage.service_urls_expire_in`, 5 minutes by default). The access check happens before the redirect, not after.
- **Public services.** On a `public: true` service the redirect still checks access, but it points at a permanent, unsigned bucket URL that anyone can reuse.
- **`ActiveStorage::DiskController`**, and the streaming endpoint of active_storage_encryption. They serve signed, expiring URLs that a check above already issued. Only `reject_authorization_header` applies to them.

## License

MIT

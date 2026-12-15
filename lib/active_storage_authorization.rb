# frozen_string_literal: true

require 'active_support'
require 'active_support/core_ext/numeric/time'
require 'active_storage_authorization/version'

# Default-deny file serving for Active Storage. A blob is served only when a
# record it is attached to opts in, and direct uploads require a signed-in
# user (or are switched off). See README.md.
module ActiveStorageAuthorization
  DIRECT_UPLOAD_MODES = %i[signed_in deny].freeze
  UPLOADER_METADATA_KEY = 'uploaded_by_user_id'

  autoload :Blob, 'active_storage_authorization/blob'
  autoload :Attachment, 'active_storage_authorization/attachment'
  autoload :CurrentUser, 'active_storage_authorization/current_user'
  autoload :ServingGuard, 'active_storage_authorization/serving_guard'
  autoload :DirectUploadMinting, 'active_storage_authorization/direct_upload_minting'
  autoload :DirectUploadGuard, 'active_storage_authorization/direct_upload_guard'
  autoload :EncryptedDirectUploadGuard, 'active_storage_authorization/encrypted_direct_upload_guard'
  autoload :AuthorizationHeaderGuard, 'active_storage_authorization/authorization_header_guard'

  # Evaluated inside the Active Storage controller (so `cookies`, `request`
  # and `session` are available); returns the signed-in user or nil.
  mattr_accessor :current_user, default: -> {}

  # :signed_in lets signed-in users mint direct uploads and stamps them as the
  # uploader; :deny refuses every direct upload.
  mattr_accessor :direct_uploads, default: :signed_in

  # Per-IP limit on minting direct uploads; nil turns it off. Read once at
  # boot, unlike the other settings.
  mattr_accessor :direct_upload_rate_limit, default: { to: 60, within: 10.minutes }

  # Refuse any Active Storage request that carries an Authorization header, so
  # an API bearer token can never fall back to a browser session cookie. Off by
  # default: browsers send HTTP basic auth on every request to a protected
  # staging site, which would make every file a 403.
  mattr_accessor :reject_authorization_header, default: false

  def self.configure
    yield self
  end

  # The controllers that serve blob bytes or redirect to them. Include extra
  # guards (virus scan status, processing state) into these.
  def self.serving_controllers
    [
      ActiveStorage::Blobs::RedirectController,
      ActiveStorage::Blobs::ProxyController,
      ActiveStorage::Representations::RedirectController,
      ActiveStorage::Representations::ProxyController
    ]
  end

  def self.install!
    unless DIRECT_UPLOAD_MODES.include?(direct_uploads)
      raise ArgumentError, "direct_uploads must be one of #{DIRECT_UPLOAD_MODES.inspect}, got #{direct_uploads.inspect}"
    end

    ActiveStorage::BaseController.include(AuthorizationHeaderGuard)
    serving_controllers.each { |controller| controller.include(ServingGuard) }
    ActiveStorage::DirectUploadsController.include(DirectUploadGuard)
    install_encryption_guards if defined?(ActiveStorageEncryption::Engine)
  end

  # active_storage_encryption's controllers inherit from ActionController::Base,
  # so nothing included into Active Storage's own reaches them.
  def self.install_encryption_guards
    ActiveStorageEncryption::EncryptedBlobProxyController.include(AuthorizationHeaderGuard)
    ActiveStorageEncryption::EncryptedBlobsController.include(AuthorizationHeaderGuard, EncryptedDirectUploadGuard)
  end
  private_class_method :install_encryption_guards
end

require 'active_storage_authorization/railtie' if defined?(Rails::Railtie)

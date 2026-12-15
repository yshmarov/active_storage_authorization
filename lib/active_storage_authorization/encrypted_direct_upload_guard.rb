# frozen_string_literal: true

module ActiveStorageAuthorization
  # For active_storage_encryption, whose one controller both mints direct
  # uploads (create_direct_upload) and receives their bytes (update).
  module EncryptedDirectUploadGuard
    extend ActiveSupport::Concern
    include DirectUploadMinting

    included do
      guard_direct_upload_minting :create_direct_upload
      before_action :stamp_uploader, only: :create_direct_upload
      before_action :refuse_denied_upload, only: :update
    end

    private

    # This controller reads params directly, so there is no blob_args to wrap.
    def stamp_uploader
      blob = params[:blob]
      return unless blob.is_a?(ActionController::Parameters)

      metadata = blob[:metadata]
      metadata = ActionController::Parameters.new unless metadata.is_a?(ActionController::Parameters)
      blob[:metadata] = metadata.merge(UPLOADER_METADATA_KEY => active_storage_user.id)
    end

    # In :signed_in mode the signed token is the permission, as it is for
    # Active Storage's own disk service.
    def refuse_denied_upload
      head :forbidden if ActiveStorageAuthorization.direct_uploads == :deny
    end
  end
end

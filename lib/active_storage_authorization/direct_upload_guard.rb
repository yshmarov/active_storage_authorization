# frozen_string_literal: true

module ActiveStorageAuthorization
  module DirectUploadGuard
    extend ActiveSupport::Concern
    include DirectUploadMinting

    included do
      guard_direct_upload_minting :create
      prepend UploaderStamp
    end

    # Prepended so it wraps the controller's own blob_args, and merged last so
    # a client can't claim someone else as the uploader.
    module UploaderStamp
      private

      def blob_args
        super.deep_merge(metadata: { UPLOADER_METADATA_KEY => active_storage_user.id })
      end
    end
  end
end

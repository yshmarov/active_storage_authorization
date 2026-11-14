# frozen_string_literal: true

module ActiveStorageAuthorization
  module DirectUploadGuard
    extend ActiveSupport::Concern
    include CurrentUser

    included do
      if (limit = ActiveStorageAuthorization.direct_upload_rate_limit)
        rate_limit to: limit.fetch(:to), within: limit.fetch(:within), only: :create,
                   by: -> { request.remote_ip }, with: -> { head :too_many_requests }
      end

      before_action :authorize_direct_upload, only: :create
      prepend UploaderStamp
    end

    private

    def authorize_direct_upload
      head :forbidden if ActiveStorageAuthorization.direct_uploads == :deny || active_storage_user.nil?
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

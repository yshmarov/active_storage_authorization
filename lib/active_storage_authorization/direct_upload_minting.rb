# frozen_string_literal: true

module ActiveStorageAuthorization
  # Who may mint a direct upload, and how often, whichever controller does it.
  module DirectUploadMinting
    extend ActiveSupport::Concern
    include CurrentUser

    class_methods do
      def guard_direct_upload_minting(action)
        if (limit = ActiveStorageAuthorization.direct_upload_rate_limit)
          rate_limit to: limit.fetch(:to), within: limit.fetch(:within), only: action,
                     by: -> { request.remote_ip }, with: -> { head :too_many_requests }
        end

        before_action :authorize_direct_upload, only: action
      end
    end

    private

    def authorize_direct_upload
      head :forbidden if ActiveStorageAuthorization.direct_uploads == :deny || active_storage_user.nil?
    end
  end
end

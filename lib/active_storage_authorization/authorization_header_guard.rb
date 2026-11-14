# frozen_string_literal: true

module ActiveStorageAuthorization
  module AuthorizationHeaderGuard
    extend ActiveSupport::Concern

    included do
      prepend_before_action :reject_authorization_header
    end

    private

    def reject_authorization_header
      return unless ActiveStorageAuthorization.reject_authorization_header && request.authorization.present?

      no_store
      head :forbidden
    end
  end
end

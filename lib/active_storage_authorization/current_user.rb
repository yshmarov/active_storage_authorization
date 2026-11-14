# frozen_string_literal: true

module ActiveStorageAuthorization
  module CurrentUser
    private

    def active_storage_user
      return @active_storage_user if defined?(@active_storage_user)

      @active_storage_user = instance_exec(&ActiveStorageAuthorization.current_user)
    end
  end
end

# frozen_string_literal: true

module ActiveStorageAuthorization
  class Railtie < Rails::Railtie
    initializer 'active_storage_authorization.models' do
      ActiveSupport.on_load(:active_storage_blob) { include ActiveStorageAuthorization::Blob }
      ActiveSupport.on_load(:active_storage_attachment) { include ActiveStorageAuthorization::Attachment }
    end

    # Registered before the app's own to_prepare blocks, so these guards run
    # ahead of any the app adds to the same controllers.
    config.to_prepare { ActiveStorageAuthorization.install! }
  end
end

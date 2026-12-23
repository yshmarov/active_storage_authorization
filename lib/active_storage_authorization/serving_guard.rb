# frozen_string_literal: true

module ActiveStorageAuthorization
  module ServingGuard
    extend ActiveSupport::Concern
    include CurrentUser

    included do
      before_action :authorize_active_storage_blob
      # Rails generates the variant in this callback; declaring it again moves
      # it behind the guard.
      before_action :set_representation if private_method_defined?(:set_representation)
    end

    private

    def authorize_active_storage_blob
      return if @blob.active_storage_publicly_accessible?

      # Private bytes and the signed URL a redirect carries must not outlive
      # this access check in a browser or shared cache.
      no_store
      return if @blob.active_storage_accessible_to?(active_storage_user, session: session)
      # A direct upload has no attachment until its form is saved, but editors
      # like Lexxy preview it right away, so its uploader may read it.
      return if @blob.active_storage_uploaded_by?(active_storage_user)

      head :forbidden
    end

    def http_cache_forever(public: false, &)
      return yield if response.cache_control[:no_store]

      super
    end

    def expires_in(...)
      super unless response.cache_control[:no_store]
    end
  end
end

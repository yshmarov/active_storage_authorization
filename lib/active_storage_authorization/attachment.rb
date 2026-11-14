# frozen_string_literal: true

module ActiveStorageAuthorization
  module Attachment
    def active_storage_publicly_accessible?
      authorizing_record.try(:active_storage_publicly_accessible?)
    end

    def active_storage_accessible_to?(user, session:)
      authorizing_record.try(:active_storage_accessible_to?, user, session: session)
    end

    private

    # Files embedded in rich text are attached to the ActionText::RichText row,
    # not to the model that owns it, so they take that model's access.
    def authorizing_record
      if defined?(ActionText::RichText) && record.is_a?(ActionText::RichText)
        record.record
      else
        record
      end
    end
  end
end

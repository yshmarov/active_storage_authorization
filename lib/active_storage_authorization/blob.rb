# frozen_string_literal: true

module ActiveStorageAuthorization
  module Blob
    def active_storage_publicly_accessible?
      attachments.includes(:record).any?(&:active_storage_publicly_accessible?)
    end

    def active_storage_accessible_to?(user, session:)
      attachments.includes(:record).any? do |attachment|
        attachment.active_storage_accessible_to?(user, session: session)
      end
    end

    def active_storage_uploaded_by?(user)
      user.present? && attachments.none? && metadata[UPLOADER_METADATA_KEY].to_s == user.id.to_s
    end
  end
end

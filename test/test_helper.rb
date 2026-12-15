# frozen_string_literal: true

ENV['RAILS_ENV'] = 'test'
ENV['DATABASE_URL'] = 'sqlite3::memory:'

require 'tmpdir'
require 'rails'
require 'active_record/railtie'
require 'action_controller/railtie'
require 'active_storage/engine'
require 'action_text/engine'
require 'active_storage_encryption'
require 'active_storage_authorization'
require 'minitest/autorun'

ActiveStorageAuthorization.configure do |config|
  config.current_user = -> { User.find_by(id: request.headers['X-User-Id']) }
  config.direct_upload_rate_limit = { to: 3, within: 1.minute }
end

class Dummy < Rails::Application
  config.root = __dir__
  config.eager_load = false
  config.logger = Logger.new(nil)
  config.secret_key_base = 'test'
  config.hosts.clear
  config.active_storage.service = :test
  config.active_storage.service_configurations = {
    test: { service: 'Disk', root: Dir.mktmpdir },
    encrypted: { service: 'EncryptedDisk', root: Dir.mktmpdir, private_url_policy: 'stream' }
  }
  config.active_record.encryption.primary_key = 'test'
  config.active_record.encryption.deterministic_key = 'test'
  config.active_record.encryption.key_derivation_salt = 'test'
  config.action_controller.cache_store = :memory_store
  config.action_controller.allow_forgery_protection = false
end
Rails.application.initialize!
Rails.application.routes.append { mount ActiveStorageEncryption::Engine, at: '/encrypted' }
Rails.application.reload_routes!

ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:users)
  create_table(:profiles)
  create_table(:articles)
  create_table(:documents) { |t| t.references :user }
  create_table(:notes) { |t| t.references :user }

  create_table :active_storage_blobs do |t|
    t.string :key, null: false
    t.string :filename, null: false
    t.string :content_type
    t.text :metadata
    t.string :service_name, null: false
    t.bigint :byte_size, null: false
    t.string :checksum
    t.string :encryption_key
    t.datetime :created_at, null: false
    t.index :key, unique: true
  end

  create_table :active_storage_attachments do |t|
    t.string :name, null: false
    t.references :record, null: false, polymorphic: true, index: false
    t.references :blob, null: false
    t.datetime :created_at, null: false
  end

  create_table :active_storage_variant_records do |t|
    t.belongs_to :blob, null: false, index: false
    t.string :variation_digest, null: false
  end

  create_table :action_text_rich_texts do |t|
    t.string :name, null: false
    t.text :body
    t.references :record, null: false, polymorphic: true, index: false
    t.timestamps
  end
end

class User < ActiveRecord::Base; end

class Profile < ActiveRecord::Base
  has_one_attached :photo

  def active_storage_publicly_accessible? = true
end

class Document < ActiveRecord::Base
  belongs_to :user
  has_one_attached :file

  def active_storage_accessible_to?(user, **) = user == self.user
end

class Article < ActiveRecord::Base
  has_rich_text :body

  def active_storage_publicly_accessible? = true
end

class Note < ActiveRecord::Base
  belongs_to :user
  has_rich_text :body

  def active_storage_accessible_to?(user, **) = user == self.user
end

class ActiveStorageAuthorizationTestCase < ActionDispatch::IntegrationTest
  setup { ActionController::Base.cache_store.clear }

  private

  def as(user) = { 'X-User-Id' => user&.id.to_s }

  def file = { io: StringIO.new('hello'), filename: 'hello.txt', content_type: 'text/plain' }

  def embedding(blob) = %(<action-text-attachment sgid="#{blob.attachable_sgid}"></action-text-attachment>)

  def with_config(**settings)
    previous = settings.keys.index_with { |key| ActiveStorageAuthorization.public_send(key) }
    settings.each { |key, value| ActiveStorageAuthorization.public_send(:"#{key}=", value) }
    yield
  ensure
    previous.each { |key, value| ActiveStorageAuthorization.public_send(:"#{key}=", value) }
  end
end

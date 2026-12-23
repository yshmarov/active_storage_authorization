# frozen_string_literal: true

require 'test_helper'

class ServingTest < ActiveStorageAuthorizationTestCase
  setup do
    @owner = User.create!
    @stranger = User.create!
    @document = Document.create!(user: @owner)
    @document.file.attach(file)
    @private_blob = @document.file.blob
  end

  test 'serves a public blob to anyone, with long-lived public caching' do
    profile = Profile.create!
    profile.photo.attach(file)

    get rails_blob_path(profile.photo.blob)
    assert_response :redirect

    get rails_storage_proxy_path(profile.photo.blob)
    assert_response :success
    assert_includes response.headers['Cache-Control'], 'public'
  end

  test 'serves a private blob to a user the record allows, never cached' do
    get rails_storage_redirect_path(@private_blob), headers: as(@owner)
    assert_response :redirect
    assert_equal 'no-store', response.headers['Cache-Control']

    get rails_storage_proxy_path(@private_blob), headers: as(@owner)
    assert_response :success
    assert_equal 'no-store', response.headers['Cache-Control']
  end

  test 'refuses a private blob to other users and to visitors' do
    get rails_blob_path(@private_blob), headers: as(@stranger)
    assert_response :forbidden

    get rails_blob_path(@private_blob)
    assert_response :forbidden
  end

  test 'refuses a blob whose record does not opt in' do
    blob = ActiveStorage::Blob.create_and_upload!(**file)
    ActiveStorage::Attachment.create!(name: 'file', record: @owner, blob: blob)

    get rails_blob_path(blob), headers: as(@owner)
    assert_response :forbidden
  end

  test 'serves an unattached blob only to the user stamped as its uploader' do
    blob = ActiveStorage::Blob.create_and_upload!(**file, metadata: { 'uploaded_by_user_id' => @owner.id })

    get rails_blob_path(blob), headers: as(@owner)
    assert_response :redirect

    get rails_blob_path(blob), headers: as(@stranger)
    assert_response :forbidden
  end

  test 'refuses an unattached blob with no uploader stamp' do
    blob = ActiveStorage::Blob.create_and_upload!(**file)

    get rails_blob_path(blob), headers: as(@owner)
    assert_response :forbidden
  end

  test 'a file embedded in rich text takes the access of the record owning the rich text' do
    public_blob = ActiveStorage::Blob.create_and_upload!(**file)
    private_blob = ActiveStorage::Blob.create_and_upload!(**file)
    Article.create!(body: embedding(public_blob))
    Note.create!(user: @owner, body: embedding(private_blob))

    get rails_blob_path(public_blob)
    assert_response :redirect

    get rails_blob_path(private_blob), headers: as(@owner)
    assert_response :redirect

    get rails_blob_path(private_blob), headers: as(@stranger)
    assert_response :forbidden
  end

  test 'refuses a variant before generating it' do
    blob = private_image

    downloads = capture_downloads do
      get rails_blob_representation_path(blob.signed_id, variation_key(blob), blob.filename), headers: as(@stranger)
      assert_response :forbidden

      get rails_blob_representation_proxy_path(blob.signed_id, variation_key(blob), blob.filename)
      assert_response :forbidden
    end

    assert_empty downloads
  end

  test 'serves a variant to a user the record allows' do
    blob = private_image
    blob.service.upload(blob.variant(resize_to_limit: [10, 10]).key, StringIO.new('resized'))

    get rails_blob_representation_path(blob.signed_id, variation_key(blob), blob.filename), headers: as(@owner)
    assert_response :redirect

    get rails_blob_representation_proxy_path(blob.signed_id, variation_key(blob), blob.filename), headers: as(@owner)
    assert_response :success
    assert_equal 'resized', response.body
  end

  test 'guards every controller that serves blob bytes' do
    ActiveStorageAuthorization.serving_controllers.each do |controller|
      assert_includes controller.ancestors, ActiveStorageAuthorization::ServingGuard
    end
  end

  private

  def private_image
    blob = ActiveStorage::Blob.create_and_upload!(io: StringIO.new('image'), filename: 'a.png',
                                                  content_type: 'image/png', identify: false)
    @document.file.attach(blob)
    blob
  end

  def variation_key(blob) = blob.variant(resize_to_limit: [10, 10]).variation.key

  def capture_downloads(&)
    events = []
    ActiveSupport::Notifications.subscribed(->(*, payload) { events << payload[:key] },
                                            /download.*\.active_storage/, &)
    events
  end
end

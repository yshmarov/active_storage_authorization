# frozen_string_literal: true

require 'test_helper'

# active_storage_encryption brings its own controllers, which don't inherit
# from Active Storage's.
class EncryptionEngineTest < ActiveStorageAuthorizationTestCase
  setup { @user = User.create! }

  test 'when enabled, a streaming URL refuses a request carrying an Authorization header' do
    with_config(reject_authorization_header: true) do
      get streaming_url, headers: { 'Authorization' => 'Bearer api-token' }
    end

    assert_response :forbidden
    assert_equal 'no-store', response.headers['Cache-Control']
  end

  test 'a streaming URL still serves, with or without an Authorization header, by default' do
    url = streaming_url

    get url
    assert_response :success
    assert_equal 'hello', response.body

    get url, headers: { 'Authorization' => 'Basic c3RhZ2luZzpwYXNz' }
    assert_response :success
  end

  test 'a visitor cannot mint a direct upload' do
    assert_no_difference('ActiveStorage::Blob.count') { mint({}) }

    assert_response :forbidden
  end

  test 'a signed-in user can mint a direct upload, upload to it, and is stamped as its uploader' do
    mint(as(@user), metadata: { uploaded_by_user_id: User.create!.id, note: 'kept' })

    assert_response :success
    assert_equal({ 'uploaded_by_user_id' => @user.id, 'note' => 'kept' },
                 minted_blob.metadata.slice('uploaded_by_user_id', 'note'))

    upload
    assert_response :success
    assert_equal 'hello', minted_blob.download
  end

  test 'a metadata value that is not an object does not avoid the stamp' do
    mint(as(@user), metadata: 'x')

    assert_response :success
    assert_equal @user.id, minted_blob.metadata['uploaded_by_user_id']
  end

  test 'direct_uploads :deny refuses minting, and an upload that was already minted' do
    mint(as(@user))
    minted = response.parsed_body

    with_config(direct_uploads: :deny) do
      upload(minted)
      assert_response :forbidden

      mint(as(@user))
      assert_response :forbidden
    end
  end

  test 'minting is rate limited per IP, but uploading is not' do
    3.times { mint(as(@user)) }
    minted = response.parsed_body

    mint(as(@user))
    assert_response :too_many_requests

    upload(minted)
    assert_response :success
  end

  private

  def streaming_url
    blob = ActiveStorage::Blob.create_and_upload!(**file, service_name: 'encrypted')
    ActiveStorage::Current.set(url_options: { host: 'www.example.com', protocol: 'http' }) { blob.url }
  end

  def mint(headers, **blob)
    post '/encrypted/blob/direct-uploads', headers: headers, as: :json, params: {
      service_name: 'encrypted',
      blob: { filename: 'a.txt', byte_size: 5, checksum: Digest::MD5.base64digest('hello'), content_type: 'text/plain', **blob }
    }
  end

  def upload(minted = response.parsed_body)
    @minted_blob = ActiveStorage::Blob.find_signed!(minted['signed_id'])
    details = minted['direct_upload']
    put details['url'], params: 'hello', headers: details['headers']
  end

  def minted_blob = @minted_blob || ActiveStorage::Blob.find_signed!(response.parsed_body['signed_id'])
end

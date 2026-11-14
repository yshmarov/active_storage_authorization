# frozen_string_literal: true

require 'test_helper'

class DirectUploadsTest < ActiveStorageAuthorizationTestCase
  setup { @user = User.create! }

  test 'a signed-in user can mint a direct upload and is stamped as its uploader' do
    mint(as(@user))

    assert_response :success
    assert_equal @user.id, minted_blob.metadata['uploaded_by_user_id']
  end

  test 'a client cannot claim someone else as the uploader' do
    mint(as(@user), metadata: { uploaded_by_user_id: User.create!.id })

    assert_response :success
    assert_equal @user.id, minted_blob.metadata['uploaded_by_user_id']
  end

  test 'a visitor cannot mint a direct upload' do
    mint({})

    assert_response :forbidden
  end

  test 'direct_uploads :deny refuses signed-in users too' do
    with_config(direct_uploads: :deny) { mint(as(@user)) }

    assert_response :forbidden
  end

  test 'minting is rate limited per IP' do
    3.times { mint(as(@user)) }
    assert_response :success

    mint(as(@user))
    assert_response :too_many_requests
  end

  test 'an unknown direct_uploads mode fails loudly' do
    with_config(direct_uploads: :open) do
      error = assert_raises(ArgumentError) { ActiveStorageAuthorization.install! }
      assert_includes error.message, ':open'
    end
  end

  private

  def mint(headers, **blob)
    post rails_direct_uploads_path, headers: headers, as: :json, params: {
      blob: { filename: 'a.txt', byte_size: 5, checksum: 'x' * 24, content_type: 'text/plain', **blob }
    }
  end

  def minted_blob = ActiveStorage::Blob.find_signed!(response.parsed_body['signed_id'])
end

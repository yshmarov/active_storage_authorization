# frozen_string_literal: true

require 'test_helper'

class AuthorizationHeaderTest < ActiveStorageAuthorizationTestCase
  setup do
    @owner = User.create!
    @document = Document.create!(user: @owner)
    @document.file.attach(file)
  end

  test 'when enabled, a request carrying an Authorization header is refused even with a valid session' do
    with_config(reject_authorization_header: true) do
      get rails_blob_path(@document.file.blob), headers: as(@owner).merge('Authorization' => 'Bearer api-token')
    end

    assert_response :forbidden
    assert_equal 'no-store', response.headers['Cache-Control']
  end

  test 'is off by default, so HTTP basic auth in front of the app keeps working' do
    get rails_blob_path(@document.file.blob), headers: as(@owner).merge('Authorization' => 'Basic c3RhZ2luZzpwYXNz')

    assert_response :redirect
  end
end

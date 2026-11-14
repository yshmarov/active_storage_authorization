# frozen_string_literal: true

require_relative 'lib/active_storage_authorization/version'

Gem::Specification.new do |spec|
  spec.name = 'active_storage_authorization'
  spec.version = ActiveStorageAuthorization::VERSION
  spec.authors = ['Yaroslav Shmarov']
  spec.email = ['yaroslav.shmarov@clickfunnels.com']

  spec.summary = 'Default-deny file serving for Active Storage: records opt in to who may download their files.'
  spec.description = <<~DESC
    Rails serves any Active Storage file to anyone holding its URL. This gem
    flips that: a file is served only when a record it is attached to says the
    current user may see it (or that it is public). Private responses are never
    cached, direct uploads require a signed-in user and are rate limited, and
    files embedded in rich text inherit their owning record's access.
  DESC
  spec.homepage = 'https://github.com/yshmarov/active_storage_authorization'
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 3.2'

  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = spec.homepage
  spec.metadata['changelog_uri'] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata['bug_tracker_uri'] = "#{spec.homepage}/issues"
  spec.metadata['rubygems_mfa_required'] = 'true'

  spec.files = Dir['lib/**/*', 'MIT-LICENSE', 'README.md', 'CHANGELOG.md', 'SECURITY.md']
  spec.require_paths = ['lib']

  spec.add_dependency 'activestorage', '>= 7.2', '< 9'
  spec.add_dependency 'railties', '>= 7.2', '< 9'
end

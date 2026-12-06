# frozen_string_literal: true

require 'json'
require 'sawyer'

# The releases of metanorma/packed-metanorma as the GitHub API states them
# (three, one of them a draft), read into the resources Octokit hands a caller
module MnenvSpecSupport
  module PackedReleases
    FIXTURE = File.expand_path('../fixtures/packed-metanorma-releases.json', __dir__)

    def packed_releases
      agent = Sawyer::Agent.new('https://api.github.com')
      JSON.parse(File.read(FIXTURE)).map do |release|
        Sawyer::Resource.new(agent, release)
      end
    end
  end
end

RSpec.configure do |config|
  config.include MnenvSpecSupport::PackedReleases
end

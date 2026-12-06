# frozen_string_literal: true

require 'json'

module Mnenv
  # The packed Metanorma releases a data directory holds; read live from the
  # repository's releases while the directory holds no file
  class BinaryRepository < Repository
    def version_class = BinaryVersion
    def source_name = :binary

    def all
      read_live if @versions_cache.empty? && !@read_from_file
      super
    end

    # The 'v' a release tag carries is not part of the version
    def find(version_number)
      super(version_number.to_s.sub(/\Av/, ''))
    end

    # Check if a version is available for the current platform
    def available_for_platform?(version_number)
      version = find(version_number)
      return false unless version

      platform = detect_platform
      version.assets.any? { |asset| asset == "metanorma-#{platform}" || asset.include?(platform) }
    end

    protected

    def load
      super
      @read_from_file = File.file?(@versions_file_path)
    end

    # A binary version carries its platforms, which the framework's
    # serialization keeps and the base attributes alone do not
    def version_hash(version)
      JSON.parse(version.to_json)
    end

    private

    def read_live
      live_fetcher.fetch_all.each do |version|
        @versions_cache[version.version] = version
      end
    end

    def live_fetcher
      Binary::Fetcher.new(repository: self)
    end

    def detect_platform
      case RbConfig::CONFIG['host_os']
      when /linux/ then 'linux'
      when /darwin/ then 'macos'
      when /mswin|mingw|cygwin/ then 'windows'
      else 'unknown'
      end
    end
  end
end

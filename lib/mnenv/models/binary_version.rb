# frozen_string_literal: true

module Mnenv
  class BinaryVersion < ArtifactVersion
    attribute :tag_name, :string
    attribute :html_url, :string
    attribute :platforms, :hash, collection: true, default: []

    key_value do
      map 'version', to: :version
      map 'published_at', to: :published_at
      map 'parsed_at', to: :parsed_at
      map 'tag_name', to: :tag_name
      map 'html_url', to: :html_url
      map 'platforms', to: :platforms
    end

    # The ways one architecture is spelled in an asset name and on a machine
    ARCHITECTURE_NAMES = {
      'arm64' => %w[arm64 aarch64],
      'aarch64' => %w[aarch64 arm64]
    }.freeze

    # Binary versions use plain version display (no 'v' prefix)
    def display_name = version

    # Get list of available assets for this release
    def assets
      platforms.map { |platform| platform['filename'] }
    end

    # Check if binary is available for a specific platform
    def binary_for_platform?(platform)
      assets.any? { |asset| asset == "metanorma-#{platform}" }
    end

    # Find the best matching platform entry for current system
    # Returns the platform hash with url, format, etc.
    def find_platform(name:, arch:, variant: nil, format: nil)
      architectures = ARCHITECTURE_NAMES.fetch(arch, [arch])
      candidates = platforms.select do |platform|
        platform['name'] == name && architectures.include?(platform['arch'])
      end

      # Filter by variant
      # - If variant is specified, match platforms with that variant
      # - If variant is nil, match platforms WITHOUT a variant (glibc, not musl)
      candidates = if variant
                     candidates.select { |platform| platform['variant'] == variant }
                   else
                     candidates.select { |platform| platform['variant'].nil? }
                   end

      # Filter by format if specified
      candidates = candidates.select { |platform| platform['format'] == format } if format

      candidates.first
    end

    # Get download URL for a specific platform/arch combination
    def download_url(name:, arch:, variant: nil, format: nil)
      platform = find_platform(name: name, arch: arch, variant: variant, format: format)
      platform&.dig('url')
    end

    # Get available platform names
    def available_platforms
      platforms.map { |platform| platform['name'] }.uniq
    end

    # Get available architectures for a platform
    def available_arches_for(platform_name)
      platforms.select { |platform| platform['name'] == platform_name }.map { |platform| platform['arch'] }.uniq
    end
  end
end

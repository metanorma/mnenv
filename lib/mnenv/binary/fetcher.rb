# frozen_string_literal: true

require 'octokit'

module Mnenv
  module Binary
    # Reads the releases of the packed Metanorma repository: one version per
    # published release, and one platform entry per asset the release carries,
    # read from the asset's name as the release prints it
    class Fetcher < Mnenv::Fetcher
      REPOSITORY = 'metanorma/packed-metanorma'
      RELEASE_TAG = /\Av(?<version>\d+\.\d+\.\d+[\w.]*)\z/
      # metanorma-<platform>[-<variant>]-<arch>.<format>, or the setup
      # installer of one platform: metanorma-setup-<version>-...
      ASSET_NAME = /\Ametanorma-
        (?:setup-\d+\.\d+\.\d+[\w.]*-)?
        (?<platform>darwin|macos|linux|windows)
        (?<parts>(?:-[a-z0-9_]+)*?)
        \.(?<format>tgz|exe\.zip|zip|exe|pkg|msi)\z/x
      ARCHITECTURES = %w[arm64 aarch64 x86_64 x64].freeze
      ARCHIVE_FORMATS = { 'exe.zip' => 'zip' }.freeze

      def fetch_all
        versions_from(releases)
      end

      # The versions a list of releases states, newest last; a draft release
      # states nothing yet
      def versions_from(releases)
        releases.reject(&:draft).filter_map { |release| version_from(release) }.sort_by(&:version)
      end

      private

      def releases
        client.releases(REPOSITORY)
      rescue Octokit::Error => e
        warn "Warning: Failed to fetch binary releases: #{e.message}"
        []
      end

      # GITHUB_TOKEN (GitHub Actions) or GH_TOKEN (GitHub CLI) raises the rate
      # limit; without one the call is unauthenticated
      def client
        @client ||= begin
          token = ENV['GITHUB_TOKEN'] || ENV['GH_TOKEN']
          options = { auto_paginate: true }
          options[:access_token] = token if token
          Octokit::Client.new(**options)
        end
      end

      def version_from(release)
        version = release.tag_name[RELEASE_TAG, :version]
        return unless version

        BinaryVersion.new(
          version: version,
          published_at: release.published_at,
          parsed_at: Time.now.utc,
          tag_name: release.tag_name,
          html_url: release.html_url,
          platforms: platforms_from(release.assets)
        )
      end

      def platforms_from(assets)
        assets.filter_map do |asset|
          match = ASSET_NAME.match(asset.name)
          next unless match

          parts = match[:parts].split('-').reject(&:empty?)
          platform = {
            'name' => match[:platform],
            'format' => ARCHIVE_FORMATS.fetch(match[:format], match[:format]),
            'filename' => asset.name,
            'url' => asset.browser_download_url,
            'size' => asset.size
          }
          architecture = parts.find { |part| ARCHITECTURES.include?(part) }
          variant = (parts - [architecture]).first
          platform['arch'] = architecture if architecture
          platform['variant'] = variant if variant
          platform
        end
      end

      def default_repository
        @default_repository ||= BinaryRepository.new
      end
    end
  end
end

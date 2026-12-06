# frozen_string_literal: true

require 'thor'
require 'json'

module Mnenv
  autoload :BinaryRepository, 'mnenv/binary_repository'
  autoload :JsonFormatter, 'mnenv/json_formatter'
  autoload :Binary, 'mnenv/binary'

  class BinaryCommand < Thor
    include Mnenv::Commands::VersionList

    desc 'list', 'List all Binary (packed-metanorma) versions'
    method_option :format, type: :string, aliases: '-f', default: 'text'
    def list
      repo = BinaryRepository.new
      versions = repo.all

      case options[:format]
      when 'json'
        output = JsonFormatter.format_versions(versions)
        output['platform'] = 'binary'
        puts JSON.pretty_generate(output)
      else
        list_versions_text(versions, 'Binary (packed-metanorma)')
      end
    end

    desc 'refresh', 'Fetch and add new Binary versions'
    def refresh
      fetcher = build_fetcher
      existing = fetcher.repository.all.map(&:version)
      remote_versions = fetcher.fetch_all
      new_versions = remote_versions.reject { |v| existing.include?(v.version) }

      if new_versions.empty?
        puts 'No new Binary versions found'
      else
        fetcher.repository.save_all(new_versions)
        puts "Added #{new_versions.size} new Binary versions"
      end
    end

    desc 'revamp', 'Re-fetch all Binary versions'
    def revamp
      fetcher = build_fetcher
      versions = fetcher.fetch_and_save
      puts "Revamped #{versions.size} Binary versions"
    end

    desc 'update VERSION', 'Update a specific Binary version'
    def update(version)
      fetcher = build_fetcher
      versions = fetcher.fetch_all
      target = versions.find { |v| v.version == version.sub(/\Av/, '') }

      if target
        fetcher.repository.save(target)
        puts "Updated Binary version #{target.version}"
      else
        puts "Binary version #{version} not found"
        exit 1
      end
    end

    private

    def build_fetcher
      Binary::Fetcher.new
    end
  end
end

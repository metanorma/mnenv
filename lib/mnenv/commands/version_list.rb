# frozen_string_literal: true

module Mnenv
  module Commands
    # The listing every platform command prints for `list` in text
    module VersionList
      private

      def list_versions_text(versions, name)
        puts "#{name} versions (#{versions.size}):"
        versions.each do |v|
          published = v.published_at ? " (#{v.published_at.strftime('%Y-%m-%d')})" : ''
          puts "  #{v.display_name}#{published}"
        end
      end
    end
  end
end

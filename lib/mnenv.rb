# frozen_string_literal: true

require 'lutaml/model'
require 'thor'

require_relative 'mnenv/paths'
require_relative 'mnenv/platform_detector'
require_relative 'mnenv/version_resolver'
require_relative 'mnenv/models'
require_relative 'mnenv/source_registry'
require_relative 'mnenv/sources'
require_relative 'mnenv/commands'
require_relative 'mnenv/installer'
require_relative 'mnenv/cli'

module Mnenv
  autoload :Fetcher, 'mnenv/fetcher'
  autoload :Binary, 'mnenv/binary'
end

# frozen_string_literal: true

require_relative 'online_schema_change/base'
require_relative 'online_schema_change/pt_osc'
require_relative 'online_schema_change/gh_ost'
require_relative 'online_schema_change/factory'
require_relative 'online_schema_change/migration_helpers'

module OnlineSchemaChange
  class Error < StandardError; end
  class ToolNotFoundError < Error; end
  class ExecutionError < Error; end

  class << self
    def configure
      yield(configuration)
    end

    def configuration
      @configuration ||= Configuration.new
    end
  end

  class Configuration
    attr_accessor :default_tool, :enabled, :chunk_size, :max_load, :critical_load

    def initialize
      @default_tool = 'pt-osc'
      @enabled = false
      @chunk_size = 1000
      @max_load = 'Threads_running=100'
      @critical_load = 'Threads_running=200'
    end
  end
end

# ActiveRecord::Migrationにヘルパーメソッドを追加
if defined?(ActiveRecord::Migration)
  ActiveRecord::Migration.include(OnlineSchemaChange::MigrationHelpers)
end

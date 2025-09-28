# frozen_string_literal: true

require_relative 'pt_osc'
require_relative 'gh_ost'

module OnlineSchemaChange
  class Factory
    TOOLS = {
      'pt-osc' => PtOsc,
      'gh-ost' => GhOst
    }.freeze

    class << self
      def create(tool_name, table_name, alter_statement, options = {})
        tool_class = TOOLS[tool_name.to_s]
        
        unless tool_class
          raise ArgumentError, "Unknown tool: #{tool_name}. Available tools: #{TOOLS.keys.join(', ')}"
        end

        tool_class.new(table_name, alter_statement, options)
      end

      def available_tools
        TOOLS.keys
      end

      def default_tool
        ENV.fetch('SCHEMA_CHANGE_TOOL', 'pt-osc')
      end

      def enabled?
        ENV.fetch('USE_ONLINE_SCHEMA_CHANGE', 'false').downcase == 'true'
      end
    end
  end
end

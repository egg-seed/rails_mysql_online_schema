# frozen_string_literal: true

require 'online_schema_change'

OnlineSchemaChange.configure do |config|
  # 環境変数から設定を読み込み
  config.enabled = ENV.fetch('USE_ONLINE_SCHEMA_CHANGE', 'false').downcase == 'true'
  config.default_tool = ENV.fetch('SCHEMA_CHANGE_TOOL', 'pt-osc')
  config.chunk_size = ENV.fetch('SCHEMA_CHANGE_CHUNK_SIZE', '1000').to_i
  config.max_load = ENV.fetch('SCHEMA_CHANGE_MAX_LOAD', 'Threads_running=100')
  config.critical_load = ENV.fetch('SCHEMA_CHANGE_CRITICAL_LOAD', 'Threads_running=200')
end

Rails.logger.info "[OnlineSchemaChange] Initialized with tool: #{OnlineSchemaChange.configuration.default_tool}, enabled: #{OnlineSchemaChange.configuration.enabled}"

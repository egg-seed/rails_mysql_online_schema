# frozen_string_literal: true

require_relative 'base'

module OnlineSchemaChange
  class PtOsc < Base
    def execute
      command = build_command
      
      if options[:dry_run]
        log_command("DRY RUN: #{command}")
        return true
      end

      success = execute_command(command)
      
      unless success
        raise "pt-online-schema-change failed for table #{table_name}"
      end

      success
    end

    private

    def build_command
      cmd_parts = [
        'pt-online-schema-change',
        connection_params,
        password_param,
        "--alter=\"#{alter_statement}\"",
        "D=#{database_name},t=#{table_name}",
        "--chunk-size=#{options[:chunk_size]}",
        "--max-load=#{options[:max_load]}",
        "--critical-load=#{options[:critical_load]}",
        '--execute'
      ]

      # 追加オプション
      cmd_parts << '--no-check-replication-filters' if options[:no_check_replication_filters]
      cmd_parts << '--no-check-alter' if options[:no_check_alter]
      cmd_parts << "--progress=#{options[:progress]}" if options[:progress]
      cmd_parts << "--print" if options[:print]

      cmd_parts.compact.join(' ')
    end
  end
end

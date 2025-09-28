# frozen_string_literal: true

require_relative 'base'

module OnlineSchemaChange
  class GhOst < Base
    def execute
      command = build_command
      
      if options[:dry_run]
        log_command("DRY RUN: #{command}")
        return true
      end

      success = execute_command(command)
      
      unless success
        raise "gh-ost failed for table #{table_name}"
      end

      success
    end

    private

    def build_command
      cmd_parts = [
        'gh-ost',
        "--host=#{host}",
        "--port=#{port}",
        "--user=#{username}",
        password_param,
        "--database=#{database_name}",
        "--table=#{table_name}",
        "--alter=\"#{alter_statement}\"",
        "--chunk-size=#{options[:chunk_size]}",
        "--max-load=#{options[:max_load]}",
        "--critical-load=#{options[:critical_load]}",
        '--allow-on-master',
        '--execute'
      ]

      # 追加オプション
      cmd_parts << '--assume-rbr' if options[:assume_rbr]
      cmd_parts << '--cut-over=atomic' if options[:cut_over] == 'atomic'
      cmd_parts << "--throttle-control-replicas=#{options[:throttle_control_replicas]}" if options[:throttle_control_replicas]
      cmd_parts << '--initially-drop-ghost-table' if options[:initially_drop_ghost_table]
      cmd_parts << '--initially-drop-old-table' if options[:initially_drop_old_table]
      cmd_parts << '--ok-to-drop-table' if options[:ok_to_drop_table]

      cmd_parts.compact.join(' ')
    end

    def password_param
      password.present? ? "--password=\"#{password}\"" : ""
    end
  end
end

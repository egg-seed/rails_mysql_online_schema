# frozen_string_literal: true

module OnlineSchemaChange
  class Base
    attr_reader :table_name, :alter_statement, :options

    def initialize(table_name, alter_statement, options = {})
      @table_name = table_name
      @alter_statement = alter_statement
      @options = default_options.merge(options)
    end

    def execute
      raise NotImplementedError, "Subclasses must implement #execute"
    end

    protected

    def database_config
      @database_config ||= ActiveRecord::Base.connection_db_config.configuration_hash
    end

    def database_name
      database_config[:database]
    end

    def host
      database_config[:host] || 'localhost'
    end

    def port
      database_config[:port] || 3306
    end

    def username
      database_config[:username]
    end

    def password
      database_config[:password]
    end

    def connection_params
      "--host=#{host} --port=#{port} --user=#{username}"
    end

    def password_param
      password.present? ? "--password=#{password}" : ""
    end

    def log_command(command)
      Rails.logger.info "[OnlineSchemaChange] Executing: #{command}"
    end

    def execute_command(command)
      log_command(command)
      system(command)
    end

    private

    def default_options
      {
        chunk_size: 1000,
        max_load: 'Threads_running=100',
        critical_load: 'Threads_running=200',
        dry_run: false
      }
    end
  end
end

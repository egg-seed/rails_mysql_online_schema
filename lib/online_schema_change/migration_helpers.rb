# frozen_string_literal: true

require_relative 'factory'

module OnlineSchemaChange
  module MigrationHelpers
    def online_add_column(table_name, column_name, type, options = {})
      if use_online_schema_change?
        sql_type = type_to_sql(type, **options.slice(:limit, :precision, :scale))
        null_clause = options[:null] == false ? 'NOT NULL' : 'NULL'
        default_clause = options[:default] ? "DEFAULT #{quote(options[:default])}" : ''
        
        alter_statement = "ADD COLUMN #{column_name} #{sql_type} #{null_clause} #{default_clause}".strip
        execute_online_schema_change(table_name, alter_statement)
      else
        add_column(table_name, column_name, type, **options)
      end
    end

    def online_remove_column(table_name, column_name)
      if use_online_schema_change?
        alter_statement = "DROP COLUMN #{column_name}"
        execute_online_schema_change(table_name, alter_statement)
      else
        remove_column(table_name, column_name)
      end
    end

    def online_add_index(table_name, column_names, options = {})
      if use_online_schema_change?
        index_name = options[:name] || index_name(table_name, column_names)
        columns = Array(column_names).join(', ')
        unique_clause = options[:unique] ? 'UNIQUE' : ''
        
        alter_statement = "ADD #{unique_clause} INDEX #{index_name} (#{columns})".strip
        execute_online_schema_change(table_name, alter_statement)
      else
        add_index(table_name, column_names, **options)
      end
    end

    def online_remove_index(table_name, options = {})
      if use_online_schema_change?
        if options.is_a?(Hash)
          index_name = options[:name] || index_name(table_name, options[:column])
        else
          index_name = index_name(table_name, options)
        end
        
        alter_statement = "DROP INDEX #{index_name}"
        execute_online_schema_change(table_name, alter_statement)
      else
        remove_index(table_name, **options)
      end
    end

    def online_change_column(table_name, column_name, type, options = {})
      if use_online_schema_change?
        sql_type = type_to_sql(type, **options.slice(:limit, :precision, :scale))
        null_clause = options[:null] == false ? 'NOT NULL' : 'NULL'
        default_clause = options[:default] ? "DEFAULT #{quote(options[:default])}" : ''
        
        alter_statement = "MODIFY COLUMN #{column_name} #{sql_type} #{null_clause} #{default_clause}".strip
        execute_online_schema_change(table_name, alter_statement)
      else
        change_column(table_name, column_name, type, **options)
      end
    end

    def online_rename_column(table_name, old_name, new_name)
      if use_online_schema_change?
        # MySQLのCHANGE COLUMNを使用（型情報が必要）
        column = connection.columns(table_name).find { |c| c.name == old_name.to_s }
        raise "Column #{old_name} not found in table #{table_name}" unless column
        
        sql_type = column.sql_type
        null_clause = column.null ? 'NULL' : 'NOT NULL'
        default_clause = column.default ? "DEFAULT #{quote(column.default)}" : ''
        
        alter_statement = "CHANGE COLUMN #{old_name} #{new_name} #{sql_type} #{null_clause} #{default_clause}".strip
        execute_online_schema_change(table_name, alter_statement)
      else
        rename_column(table_name, old_name, new_name)
      end
    end

    private

    def use_online_schema_change?
      Factory.enabled? && Rails.env.production?
    end

    def execute_online_schema_change(table_name, alter_statement, options = {})
      tool_name = options[:tool] || Factory.default_tool
      tool = Factory.create(tool_name, table_name, alter_statement, options)
      
      Rails.logger.info "[OnlineSchemaChange] Using #{tool_name} for table #{table_name}: #{alter_statement}"
      
      tool.execute
    end

    def type_to_sql(type, limit: nil, precision: nil, scale: nil, **)
      case type.to_s
      when 'string'
        limit ||= 255
        "VARCHAR(#{limit})"
      when 'text'
        'TEXT'
      when 'integer'
        limit ? "INT(#{limit})" : 'INT'
      when 'bigint'
        'BIGINT'
      when 'float'
        'FLOAT'
      when 'decimal'
        precision ||= 10
        scale ||= 0
        "DECIMAL(#{precision},#{scale})"
      when 'datetime'
        'DATETIME'
      when 'timestamp'
        'TIMESTAMP'
      when 'time'
        'TIME'
      when 'date'
        'DATE'
      when 'boolean'
        'TINYINT(1)'
      when 'binary'
        'BLOB'
      else
        type.to_s.upcase
      end
    end

    def quote(value)
      connection.quote(value)
    end
  end
end

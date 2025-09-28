namespace :online_schema_change do
  desc "Test pt-online-schema-change functionality"
  task test_pt_osc: :environment do
    puts "Testing pt-online-schema-change..."
    
    # テスト用のテーブルを作成
    ActiveRecord::Base.connection.execute <<~SQL
      CREATE TABLE IF NOT EXISTS test_table (
        id INT AUTO_INCREMENT PRIMARY KEY,
        name VARCHAR(255),
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      )
    SQL
    
    # テストデータを挿入
    1000.times do |i|
      ActiveRecord::Base.connection.execute <<~SQL
        INSERT INTO test_table (name) VALUES ('Test User #{i}')
      SQL
    end
    
    puts "Created test table with 1000 records"
    
    # pt-oscを使用してカラムを追加
    tool = OnlineSchemaChange::Factory.create(
      'pt-osc',
      'test_table',
      'ADD COLUMN email VARCHAR(255)',
      {
        chunk_size: 100,
        max_load: 'Threads_running=50',
        critical_load: 'Threads_running=100',
        dry_run: false
      }
    )
    
    begin
      result = tool.execute
      puts result ? "pt-osc test completed successfully!" : "pt-osc test failed!"
    rescue => e
      puts "pt-osc test failed with error: #{e.message}"
    ensure
      # テストテーブルを削除
      ActiveRecord::Base.connection.execute "DROP TABLE IF EXISTS test_table"
      puts "Cleaned up test table"
    end
  end

  desc "Test gh-ost functionality"
  task test_gh_ost: :environment do
    puts "Testing gh-ost..."
    
    # テスト用のテーブルを作成
    ActiveRecord::Base.connection.execute <<~SQL
      CREATE TABLE IF NOT EXISTS test_table_ghost (
        id INT AUTO_INCREMENT PRIMARY KEY,
        name VARCHAR(255),
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      )
    SQL
    
    # テストデータを挿入
    1000.times do |i|
      ActiveRecord::Base.connection.execute <<~SQL
        INSERT INTO test_table_ghost (name) VALUES ('Test User #{i}')
      SQL
    end
    
    puts "Created test table with 1000 records"
    
    # gh-ostを使用してカラムを追加
    tool = OnlineSchemaChange::Factory.create(
      'gh-ost',
      'test_table_ghost',
      'ADD COLUMN email VARCHAR(255)',
      {
        chunk_size: 100,
        max_load: 'Threads_running=50',
        critical_load: 'Threads_running=100',
        assume_rbr: true,
        initially_drop_ghost_table: true,
        initially_drop_old_table: true,
        ok_to_drop_table: true,
        dry_run: false
      }
    )
    
    begin
      result = tool.execute
      puts result ? "gh-ost test completed successfully!" : "gh-ost test failed!"
    rescue => e
      puts "gh-ost test failed with error: #{e.message}"
    ensure
      # テストテーブルを削除
      ActiveRecord::Base.connection.execute "DROP TABLE IF EXISTS test_table_ghost"
      puts "Cleaned up test table"
    end
  end

  desc "Show available tools and configuration"
  task info: :environment do
    puts "Online Schema Change Configuration:"
    puts "=================================="
    puts "Enabled: #{OnlineSchemaChange::Factory.enabled?}"
    puts "Default Tool: #{OnlineSchemaChange::Factory.default_tool}"
    puts "Available Tools: #{OnlineSchemaChange::Factory.available_tools.join(', ')}"
    puts ""
    puts "Environment Variables:"
    puts "USE_ONLINE_SCHEMA_CHANGE=#{ENV['USE_ONLINE_SCHEMA_CHANGE']}"
    puts "SCHEMA_CHANGE_TOOL=#{ENV['SCHEMA_CHANGE_TOOL']}"
    puts "SCHEMA_CHANGE_CHUNK_SIZE=#{ENV['SCHEMA_CHANGE_CHUNK_SIZE']}"
    puts "SCHEMA_CHANGE_MAX_LOAD=#{ENV['SCHEMA_CHANGE_MAX_LOAD']}"
    puts "SCHEMA_CHANGE_CRITICAL_LOAD=#{ENV['SCHEMA_CHANGE_CRITICAL_LOAD']}"
  end

  desc "Enable online schema change for production"
  task enable: :environment do
    puts "To enable online schema change, set the following environment variables:"
    puts "export USE_ONLINE_SCHEMA_CHANGE=true"
    puts "export SCHEMA_CHANGE_TOOL=pt-osc  # or gh-ost"
    puts ""
    puts "Then restart your Rails application."
  end
end

class AddStatusToUsersOnline < ActiveRecord::Migration[8.0]
  disable_ddl_transaction!

  def up
    # オンラインスキーマ変更を使用してstatusカラムを追加
    online_add_column :users, :status, :string, limit: 20, default: 'active'
  end

  def down
    # オンラインスキーマ変更を使用してstatusカラムを削除
    online_remove_column :users, :status
  end
end

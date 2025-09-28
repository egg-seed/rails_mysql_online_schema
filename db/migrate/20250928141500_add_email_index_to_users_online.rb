class AddEmailIndexToUsersOnline < ActiveRecord::Migration[8.0]
  disable_ddl_transaction!

  def up
    # オンラインスキーマ変更を使用してemailにユニークインデックスを追加
    online_add_index :users, :email, unique: true, name: 'index_users_on_email_unique'
  end

  def down
    # オンラインスキーマ変更を使用してインデックスを削除
    online_remove_index :users, name: 'index_users_on_email_unique'
  end
end

# Rails 8 + MySQL オンラインスキーマ変更プロジェクト

このプロジェクトは、Rails 8とMySQLを使用して、`gh-ost`と`pt-online-schema-change`によるオンラインスキーマ変更機能を実装したサンプルアプリケーションです。

## 特徴

- **Rails 8** の最新機能を活用
- **MySQL 8.0** でのバイナリログ設定
- **pt-online-schema-change** (Percona Toolkit) のサポート
- **gh-ost** (GitHub) のサポート
- **Docker** による完全な開発環境
- 環境変数による柔軟な設定切り替え
- 開発環境と本番環境での動作分離

## 必要な環境

- Docker
- Docker Compose

## セットアップ

### 1. プロジェクトの起動

```bash
# Docker環境を起動
docker-compose up -d

# データベースの作成とマイグレーション
docker-compose exec web rails db:create
docker-compose exec web rails db:migrate
```

### 2. アプリケーションへのアクセス

ブラウザで `http://localhost:3100` にアクセスしてください。

## オンラインスキーマ変更の使用方法

### 環境変数の設定

```bash
# オンラインスキーマ変更を有効化
USE_ONLINE_SCHEMA_CHANGE=true

# 使用するツールを指定 (pt-osc または gh-ost)
SCHEMA_CHANGE_TOOL=pt-osc

# チャンクサイズの設定
SCHEMA_CHANGE_CHUNK_SIZE=1000

# 負荷制限の設定
SCHEMA_CHANGE_MAX_LOAD=Threads_running=100
SCHEMA_CHANGE_CRITICAL_LOAD=Threads_running=200
```

### マイグレーションでの使用例

#### カラムの追加

```ruby
class AddStatusToUsers < ActiveRecord::Migration[8.0]
  disable_ddl_transaction!

  def up
    online_add_column :users, :status, :string, limit: 20, default: 'active'
  end

  def down
    online_remove_column :users, :status
  end
end
```

#### インデックスの追加

```ruby
class AddEmailIndexToUsers < ActiveRecord::Migration[8.0]
  disable_ddl_transaction!

  def up
    online_add_index :users, :email, unique: true
  end

  def down
    online_remove_index :users, :email
  end
end
```

#### カラムの変更

```ruby
class ChangeUserNameLength < ActiveRecord::Migration[8.0]
  disable_ddl_transaction!

  def up
    online_change_column :users, :name, :string, limit: 500
  end

  def down
    online_change_column :users, :name, :string, limit: 255
  end
end
```

### 利用可能なヘルパーメソッド

- `online_add_column(table, column, type, options = {})`
- `online_remove_column(table, column)`
- `online_add_index(table, columns, options = {})`
- `online_remove_index(table, options = {})`
- `online_change_column(table, column, type, options = {})`
- `online_rename_column(table, old_name, new_name)`

## テストとデバッグ

### 設定情報の確認

```bash
docker-compose exec web rails online_schema_change:info
```

### pt-online-schema-changeのテスト

```bash
docker-compose exec web rails online_schema_change:test_pt_osc
```

### gh-ostのテスト

```bash
docker-compose exec web rails online_schema_change:test_gh_ost
```

## 動作原理

### 開発環境 vs 本番環境

- **開発環境**: 通常のRailsマイグレーション（高速）
- **本番環境**: オンラインスキーマ変更ツール（安全）

環境の判定は `Rails.env.production?` と `USE_ONLINE_SCHEMA_CHANGE` 環境変数で行われます。

### pt-online-schema-change

1. ゴーストテーブルを作成
2. 新しいスキーマを適用
3. トリガーでデータ同期
4. チャンク単位でデータコピー
5. テーブル入れ替え

### gh-ost

1. ゴーストテーブルを作成
2. 新しいスキーマを適用
3. バイナリログでデータ同期
4. チャンク単位でデータコピー
5. アトミックなテーブル入れ替え

## ファイル構成

```
lib/online_schema_change/
├── base.rb                 # 基底クラス
├── pt_osc.rb              # pt-online-schema-change実装
├── gh_ost.rb              # gh-ost実装
├── factory.rb             # ツール選択ファクトリ
└── migration_helpers.rb   # Railsマイグレーションヘルパー

config/initializers/
└── online_schema_change.rb # 初期化設定

lib/tasks/
└── online_schema_change.rake # テスト用Rakeタスク
```

## トラブルシューティング

### よくある問題

1. **MySQL接続エラー**
   - `docker-compose logs mysql` でMySQLログを確認
   - データベース設定を確認

2. **pt-oscが見つからない**
   - `docker-compose exec web which pt-online-schema-change` で確認
   - Dockerfileでのインストールを確認

3. **gh-ostが見つからない**
   - `docker-compose exec web which gh-ost` で確認
   - Dockerfileでのインストールを確認

4. **バイナリログエラー**
   - `docker/mysql/my.cnf` の設定を確認
   - MySQLの再起動が必要な場合があります

### ログの確認

```bash
# アプリケーションログ
docker-compose logs web

# MySQLログ
docker-compose logs mysql

# 特定のコンテナに入る
docker-compose exec web bash
docker-compose exec mysql bash
```

## 本番環境での注意事項

1. **事前テスト**: 必ずステージング環境でテストしてください
2. **バックアップ**: スキーマ変更前に必ずバックアップを取得
3. **監視**: CPU、メモリ、ディスクI/Oを監視
4. **ロールバック計画**: 問題発生時の対応手順を準備
5. **メンテナンス時間**: 可能な限り低負荷時間帯に実行

## 参考資料

- [pt-online-schema-change Documentation](https://docs.percona.com/percona-toolkit/pt-online-schema-change.html)
- [gh-ost Documentation](https://github.com/github/gh-ost)
- [Rails Migration Guide](https://guides.rubyonrails.org/active_record_migrations.html)
- [MySQL Binary Logging](https://dev.mysql.com/doc/refman/8.0/en/binary-log.html)

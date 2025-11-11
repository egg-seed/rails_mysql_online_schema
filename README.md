# Rails 8 + MySQL オンラインスキーマ変更サンプル

このリポジトリは、Rails 8.1.1 と MySQL 8.0 を使ってオンラインスキーマ変更（OSC: Online Schema Change）を安全に試せるサンプルアプリです。Percona Toolkit の `pt-online-schema-change` と GitHub 製 `gh-ost` を両方コンテナに同梱し、Rails マイグレーションから簡単に呼び出せるヘルパーを提供します。

👉 英語版READMEは [`README.en.md`](README.en.md) を参照してください。

## プロジェクトの目的

- アプリを止めずに MySQL のスキーマを変更するワークフローを学ぶ
- Rails 8.1 の新機能（Propshaft, Hotwire, Solid系コンポーネント）と組み合わせた実践例を提供
- Docker Compose だけで Rails + MySQL + schema change tool を再現できる開発環境を用意

## 主な構成

| パス | 役割 |
| --- | --- |
| `app/` | Rails標準のMVC・Hotwire一式 |
| `lib/online_schema_change/` | OSCファクトリ・ツール実装・マイグレーションヘルパー |
| `config/initializers/online_schema_change.rb` | 環境変数からOSC設定を読み込む初期化 |
| `lib/tasks/online_schema_change.rake` | `pt-osc` / `gh-ost` の動作確認タスク |
| `docker/` | MySQLの `my.cnf` と初期化SQL |
| `docker-compose.yml` | `mysql`, `web`, `schema_tools` の3サービス構成 |
| `bin/docker-entrypoint` | 依存解決・DB準備・MySQL起動待ちを自動化するエントリポイント |

## 必要要件

- Docker 24+ / Docker Compose v2（`docker compose` サブコマンド）
- 4GB以上のメモリ（MySQL + Rails + ツールを同時起動するため）
- macOS / Linux / WSL2 いずれか

## クイックスタート（Docker Compose）

1. 依存イメージのビルドと起動
   ```bash
   docker compose up --build -d
   ```
2. データベース作成とマイグレーション  
   `bin/docker-entrypoint` が自動で `db:create` / `db:migrate` を実行します。手動で行いたい場合は:
   ```bash
   docker compose exec web bin/rails db:prepare
   ```
3. ブラウザで `http://localhost:3100` にアクセス  
   Puma が `0.0.0.0:3000` で待ち受けており、ホスト側では3100番ポートで公開されます。

### よく使うコンテナコマンド

```bash
# Railsコンソール
docker compose exec web bin/rails console

# RSpecや任意のRailsタスク
docker compose exec web bin/rails <task>

# schema_toolsコンテナ経由でMySQLに入る
docker compose exec schema_tools bash
```

## オンラインスキーマ変更の仕組み

`config/initializers/online_schema_change.rb` で以下の環境変数を読み込み、Production環境かつ `USE_ONLINE_SCHEMA_CHANGE=true` の場合に `online_*` ヘルパーがOSCツールを呼び出します。

| 変数 | 例 | 説明 |
| --- | --- | --- |
| `USE_ONLINE_SCHEMA_CHANGE` | `true` | ProductionでOSCを有効化 |
| `SCHEMA_CHANGE_TOOL` | `pt-osc` / `gh-ost` | 既定で使用するツール |
| `SCHEMA_CHANGE_CHUNK_SIZE` | `1000` | コピー単位（ツールに渡される） |
| `SCHEMA_CHANGE_MAX_LOAD` | `Threads_running=100` | 負荷の上限 |
| `SCHEMA_CHANGE_CRITICAL_LOAD` | `Threads_running=200` | クリティカル閾値 |

`.env` やCI/CDのシークレットで値を管理し、必要に応じて `schema_tools` コンテナでテストできます。

## マイグレーションでの利用例

ヘルパーは `ActiveRecord::Migration` に mixin されており、`disable_ddl_transaction!` と併用します。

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

利用可能なヘルパー:

- `online_add_column`, `online_remove_column`
- `online_add_index`, `online_remove_index`
- `online_change_column`, `online_rename_column`

Production以外や `USE_ONLINE_SCHEMA_CHANGE=false` の場合は通常の `add_column` などが呼ばれるため、開発環境では高速に動作します。

## 動作確認タスク

```bash
# 設定値の確認
docker compose exec web bin/rails online_schema_change:info

# pt-osc / gh-ost のリハーサル
docker compose exec web bin/rails online_schema_change:test_pt_osc
docker compose exec web bin/rails online_schema_change:test_gh_ost
```

テストタスクはダミーテーブルを作成し、1000件のデータに対してカラム追加を行ったあと掃除します。`schema_tools` コンテナには `gh-ost` / `pt-online-schema-change` のバイナリがインストール済みです。

## 開発ワークフローのヒント

- `bin/setup` … Bundlerインストール、`db:prepare`、ログ/一時ファイルのクリア、`bin/dev` 起動まで自動化
- `bin/docker-entrypoint` … MySQLの起動待ち、`bundle check`、`db:create` / `db:migrate` を起動時に実行
- `docker/mysql/my.cnf` … ROW ベースのバイナリログ設定を有効化。OSCツールの要件を満たすように編集可
- `docker/mysql/init.sql` … 初期データや権限の調整に使用

## トラブルシューティング

1. **MySQLに接続できない**  
   `docker compose logs mysql` でログを確認し、`docker/mysql/my.cnf` の設定ミスをチェックしてください。
2. **ツールのバイナリが見つからない**  
   `docker compose exec web which pt-online-schema-change` / `which gh-ost` で確認し、Dockerイメージを再ビルドします。
3. **負荷が高すぎる**  
   `SCHEMA_CHANGE_CHUNK_SIZE` や `SCHEMA_CHANGE_MAX_LOAD` を下げ、`online_schema_change:test_*` で事前に検証してください。

## 参考資料

- [Percona Toolkit / pt-online-schema-change](https://docs.percona.com/percona-toolkit/pt-online-schema-change.html)
- [gh-ost](https://github.com/github/gh-ost)
- [Rails Guides: Active Record Migrations](https://guides.rubyonrails.org/active_record_migrations.html)
- [MySQL Binary Logging Reference](https://dev.mysql.com/doc/refman/8.0/en/binary-log.html)

# トラブルシューティングガイド

## 問題: `docker-compose exec web bash` でサービスが見つからない

### 解決方法

#### 1. コンテナの状態を確認
```bash
docker-compose ps
```

#### 2. webサービスが起動していない場合
```bash
# Docker Composeを再起動
docker-compose down
docker-compose up -d
```

#### 3. 直接Dockerコマンドを使用
```bash
# コンテナ名を確認
docker ps

# 直接コンテナに接続
docker exec -it rails_app bash
```

#### 4. 新しいコンテナでbashを起動
```bash
# 一時的なコンテナでbashを起動
docker-compose run --rm web bash
```

#### 5. webサービスを手動で起動
```bash
# webサービスのみを起動
docker-compose up web
```

## 使用可能なコマンド例

### テスト実行
```bash
# pt-online-schema-changeのテスト
docker-compose exec web bundle exec rails online_schema_change:test_pt_osc

# gh-ostのテスト  
docker-compose exec web bundle exec rails online_schema_change:test_gh_ost

# 設定情報の確認
docker-compose exec web bundle exec rails online_schema_change:info
```

### 直接コンテナでの実行
```bash
# コンテナに接続
docker exec -it rails_app bash

# コンテナ内でコマンド実行
root@container:/app# bundle exec rails online_schema_change:info
```

## Docker Composeの警告について

`version` 属性の警告は無視して構いません。最新のDocker Composeでは不要になりました。

## webサービスが起動しない場合

1. **ログを確認**:
   ```bash
   docker-compose logs web
   ```

2. **MySQLの準備完了を待つ**:
   webサービスはMySQLの起動を待ってから開始されます。

3. **ポート競合の確認**:
   ポート3100が他のプロセスで使用されていないか確認してください。

4. **完全な再構築**:
   ```bash
   docker-compose down -v
   docker-compose build --no-cache
   docker-compose up -d
   ```

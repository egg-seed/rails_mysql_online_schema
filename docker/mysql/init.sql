-- MySQLユーザーにオンラインスキーマ変更に必要な権限を付与

-- rails_userに必要な権限を付与
GRANT ALL PRIVILEGES ON *.* TO 'rails_user'@'%';
GRANT SUPER ON *.* TO 'rails_user'@'%';
GRANT PROCESS ON *.* TO 'rails_user'@'%';
GRANT REPLICATION SLAVE ON *.* TO 'rails_user'@'%';
GRANT REPLICATION CLIENT ON *.* TO 'rails_user'@'%';

-- バイナリログ関連の設定
SET GLOBAL log_bin_trust_function_creators = 1;

-- 権限を反映
FLUSH PRIVILEGES;

-- データベースが存在しない場合は作成
CREATE DATABASE IF NOT EXISTS rails_mysql_online_schema_development;
CREATE DATABASE IF NOT EXISTS rails_mysql_online_schema_test;

-- 作成したデータベースに対する権限も明示的に付与
GRANT ALL PRIVILEGES ON rails_mysql_online_schema_development.* TO 'rails_user'@'%';
GRANT ALL PRIVILEGES ON rails_mysql_online_schema_test.* TO 'rails_user'@'%';

FLUSH PRIVILEGES;

# 入力チェック（バリデーション）を通らない保存でも、必須の項目が空にならないようにする。
# 一覧・検索・マッチングでよく使う列にインデックスを付けて、件数が増えても速くする。
class AddNotNullAndIndexesToItems < ActiveRecord::Migration[8.1]
  def change
    change_column_null :items, :kind, false
    change_column_null :items, :title, false
    change_column_null :items, :category, false
    change_column_null :items, :place, false
    change_column_null :items, :occurred_on, false

    add_index :items, [ :resolved, :kind, :category ]
    add_index :items, :occurred_on
  end
end

class CreateLogTagRelations < ActiveRecord::Migration[8.1]
  def change
    create_table :log_tag_relations do |l|
      l.references :log, null: false, foreign_key: true
      l.references :tag, null: false, foreign_key: true

      l.timestamps
    end
  end
end

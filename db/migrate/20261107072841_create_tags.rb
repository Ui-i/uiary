class CreateTags < ActiveRecord::Migration[8.1]
  def change
    create_table :tags do |l|
      l.string :name

      l.timestamps
    end
  end
end

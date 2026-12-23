class AddUserToTags < ActiveRecord::Migration[8.1]
  def change
    add_reference :tags, :user, null: true, foreign_key: true
  end
end

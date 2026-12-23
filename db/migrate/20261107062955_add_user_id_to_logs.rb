class AddUserIdToLogs < ActiveRecord::Migration[8.1]
  def change
    add_column :logs, :user_id, :integer
  end
end

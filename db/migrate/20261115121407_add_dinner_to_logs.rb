class AddDinnerToLogs < ActiveRecord::Migration[8.1]
  def change
    add_column :logs, :dinner, :string
  end
end

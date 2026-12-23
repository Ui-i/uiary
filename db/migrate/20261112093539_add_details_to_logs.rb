class AddDetailsToLogs < ActiveRecord::Migration[8.1]
  def change
    add_column :logs, :lat, :float
    add_column :logs, :lng, :float
  end
end

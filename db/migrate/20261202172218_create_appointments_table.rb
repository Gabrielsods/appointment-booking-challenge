class CreateAppointmentsTable < ActiveRecord::Migration[8.1]
  def change
    create_table :appointments do |t|
      t.references :user, null: false, foreign_key: true
      t.references :professional, null: false, foreign_key: true
      t.datetime :scheduled_at

      t.timestamps
    end
  end
end

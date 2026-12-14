class AddComprehensiveZambianHrFieldsToEmployees < ActiveRecord::Migration[8.1]
  def change
    add_column :employees, :date_of_birth, :date
    add_column :employees, :initials, :string
    add_column :employees, :gender, :string
    add_column :employees, :nationality, :string
    add_column :employees, :marital_status, :string
    add_column :employees, :residential_address, :text
    add_column :employees, :postal_address, :text
    add_column :employees, :passport_number, :string
    add_column :employees, :passport_country, :string
    add_column :employees, :pension_number, :string
    add_column :employees, :previous_employment_details, :text
    add_column :employees, :job_title, :string
    add_column :employees, :nature_of_employment, :string, default: 'permanent'
    add_column :employees, :place_of_engagement, :string
    add_column :employees, :working_hours, :string
    add_column :employees, :bank_name, :string
    add_column :employees, :bank_branch, :string
    add_column :employees, :bank_account_number, :string
    add_column :employees, :next_of_kin_name, :string
    add_column :employees, :next_of_kin_relationship, :string
    add_column :employees, :next_of_kin_phone, :string
    add_column :employees, :dependants_count, :integer, default: 0
  end
end
require "test_helper"

class PublicHolidayTest < ActiveSupport::TestCase
  test "between scope finds holidays in range" do
    PublicHoliday.where(holiday_date: Date.new(2099, 1, 1)..Date.new(2099, 12, 31)).delete_all
    PublicHoliday.create!(country_code: "ZM", holiday_date: Date.new(2099, 1, 1), name: "New Year 2099")
    PublicHoliday.create!(country_code: "ZM", holiday_date: Date.new(2099, 12, 25), name: "Christmas 2099")

    found = PublicHoliday.between(Date.new(2099, 1, 1), Date.new(2099, 6, 30))
    assert_equal 1, found.count
    assert_equal Date.new(2099, 1, 1), found.first.holiday_date
  ensure
    PublicHoliday.where(holiday_date: Date.new(2099, 1, 1)..Date.new(2099, 12, 31)).delete_all
  end
end

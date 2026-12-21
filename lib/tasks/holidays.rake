namespace :holidays do
  desc "Seed Zambia 2026 public holidays"
  task seed_2026: :environment do
    [
      [Date.new(2026, 1, 1),  "New Year's Day"],
      [Date.new(2026, 3, 8),  "International Women's Day"],
      [Date.new(2026, 3, 12), "Youth Day"],
      [Date.new(2026, 4, 3),  "Good Friday"],
      [Date.new(2026, 4, 4),  "Holy Saturday"],
      [Date.new(2026, 4, 6),  "Easter Monday"],
      [Date.new(2026, 5, 1),  "Labour Day"],
      [Date.new(2026, 5, 25), "Africa Freedom Day"],
      [Date.new(2026, 7, 6),  "Heroes' Day"],
      [Date.new(2026, 7, 7),  "Unity Day"],
      [Date.new(2026, 8, 3),  "Farmers' Day"],
      [Date.new(2026, 10, 18),"National Day of Prayer"],
      [Date.new(2026, 10, 24),"Independence Day"],
      [Date.new(2026, 12, 25),"Christmas Day"],
      [Date.new(2026, 12, 26),"Boxing Day"]
    ].each do |holiday_date, name|
      PublicHoliday.find_or_create_by!(country_code: "ZM", holiday_date: holiday_date) do |h|
        h.name = name
      end
    end
    puts "Seeded #{PublicHoliday.count} Zambia 2026 public holidays"
  end
end

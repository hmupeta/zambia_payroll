# Statutory parameters for Zambia, effective 2026-01-01.
# Sources:
#   - ZRA PAYE Calculator (bands): https://www.zra.org.zm/paye-calculator/
#   - NAPSA public notice (rate + ceiling)
#   - NHIMA compliance notice (rate)
#   - ZRA SDL guidance (rate)
EFFECTIVE = Date.new(2026, 1, 1)

[
  { code: 'napsa_employee_rate', value: 0.05,   description: 'NAPSA employee contribution rate (5% of gross, capped at ceiling)' },
  { code: 'napsa_employer_rate', value: 0.05,   description: 'NAPSA employer contribution rate (5% of gross, capped at ceiling)' },
  { code: 'napsa_ceiling',       value: 37_236, description: 'NAPSA monthly insurable earnings ceiling (ZMW)' },
  { code: 'nhima_employee_rate', value: 0.01,   description: 'NHIMA employee contribution rate (1% of basic salary)' },
  { code: 'nhima_employer_rate', value: 0.01,   description: 'NHIMA employer contribution rate (1% of basic salary)' },
  { code: 'sdl_rate',            value: 0.005,  description: 'Skills Development Levy rate (0.5% of gross)' }
].each do |attrs|
  StatutoryParameter.find_or_create_by!(code: attrs[:code], effective_from: EFFECTIVE) do |p|
    p.value       = attrs[:value]
    p.description = attrs[:description]
  end
end

# ZRA 2026 PAYE bands — continuous thresholds.
# First K5,100 @ 0%; K5,100-K7,100 @ 20%; K7,100-K9,200 @ 30%; above K9,200 @ 37%.
[
  { band_order: 1, lower_bound: 0,    upper_bound: 5_100, rate: 0.00 },
  { band_order: 2, lower_bound: 5_100, upper_bound: 7_100, rate: 0.20 },
  { band_order: 3, lower_bound: 7_100, upper_bound: 9_200, rate: 0.30 },
  { band_order: 4, lower_bound: 9_200, upper_bound: nil,   rate: 0.37 }
].each do |attrs|
  PayeBand.find_or_create_by!(band_order: attrs[:band_order], effective_from: EFFECTIVE) do |b|
    b.lower_bound = attrs[:lower_bound]
    b.upper_bound = attrs[:upper_bound]
    b.rate        = attrs[:rate]
  end
end

puts "Seeded statutory parameters and PAYE bands (effective #{EFFECTIVE})"


# Zambia 2026 public holidays (verify against official gazette each year).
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

puts "Seeded #{PublicHoliday.count} Zambia public holidays"

namespace :filings do
  desc "Send statutory filing reminders to Payroll Managers for overdue/upcoming filings"
  task send_reminders: :environment do
    StatutoryFilingReminderJob.perform_now
    puts "Filing reminders dispatched."
  end
end

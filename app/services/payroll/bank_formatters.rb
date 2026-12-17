module Payroll
  module BankFormatters
    REGISTRY = {
      "fnb"                => "Payroll::BankFormatters::FnbCsv",
      "absa"               => "Payroll::BankFormatters::AbsaCsv",
      "zanaco"             => "Payroll::BankFormatters::ZanacoCsv",
      "stanbic"            => "Payroll::BankFormatters::StanbicCsv",
      "standard_chartered" => "Payroll::BankFormatters::GenericCsv",
      "mtn_momo"           => "Payroll::BankFormatters::GenericCsv",
      "unassigned"         => "Payroll::BankFormatters::GenericCsv",
      "unknown"            => "Payroll::BankFormatters::GenericCsv"
    }.freeze

    def self.for(bank_key)
      class_name = REGISTRY[bank_key.to_s.downcase] || "Payroll::BankFormatters::GenericCsv"
      class_name.constantize
    end
  end
end

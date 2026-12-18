module Payroll
  module StatementParsers
    class Detector
      # Returns :mt940, :camt053, :csv, or :unknown
      def self.detect(content)
        c = content.to_s

        # CAMT.053: XML with BkToCstmrStmt element
        return :camt053 if c.lstrip.start_with?("<") && c.include?("BkToCstmrStmt")

        # MT940: contains :20: (transaction reference) and :61: (statement line) tags
        return :mt940 if c.include?(":61:") && (c.include?(":20:") || c.include?(":25:") || c.include?(":60F:"))

        # CSV: header row with `reference` column
        first_line = c.lines.first.to_s.downcase.strip
        return :csv if first_line.include?("reference") && (first_line.include?("status") || first_line.include?(","))

        :unknown
      end
    end
  end
end

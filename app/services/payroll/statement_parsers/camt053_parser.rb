require "nokogiri"

module Payroll
  module StatementParsers
    # Parses ISO 20022 CAMT.053 XML bank statements.
    # Handles the common namespaces by removing them before traversal.
    class Camt053Parser
      def self.parse(content)
        new(content).parse
      end

      def initialize(content)
        @content = content.to_s
      end

      def parse
        doc = Nokogiri::XML(@content)
        return [] if doc.root.nil?

        doc.remove_namespaces!

        entries = doc.xpath("//BkToCstmrStmt/Stmt/Ntry").map do |ntry|
          amt = ntry.at_xpath("Amt")&.text.to_d
          dir_flag = ntry.at_xpath("CdtDbtInd")&.text.to_s.strip

          direction = case dir_flag.upcase
                      when "DBIT" then "debit"
                      when "CRDT" then "credit"
                      else "debit"
                      end

          value_date_str = ntry.at_xpath("ValDt/Dt")&.text || ntry.at_xpath("BookgDt/Dt")&.text
          value_date = value_date_str ? (Date.parse(value_date_str) rescue nil) : nil

          end_to_end = ntry.at_xpath("NtryDtls/TxDtls/Refs/EndToEndId")&.text ||
                       ntry.at_xpath("NtryDtls/TxDtls/Refs/TxId")&.text ||
                       ntry.at_xpath("NtryRef")&.text

          rmt = ntry.at_xpath("NtryDtls/TxDtls/RmtInf/Ustrd")&.text

          {
            reference: end_to_end.to_s.strip,
            amount: amt,
            direction: direction,
            value_date: value_date,
            bank_txn_ref: ntry.at_xpath("AcctSvcrRef")&.text || ntry.at_xpath("NtryRef")&.text,
            raw_info: rmt
          }
        end.compact

        entries
      rescue StandardError
        []
      end
    end
  end
end

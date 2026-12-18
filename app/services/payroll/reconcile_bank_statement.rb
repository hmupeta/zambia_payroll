require "csv"

module Payroll
  class ReconcileBankStatement
    Result = Data.define(:matched, :unmatched, :errors, :format)

    def self.call(batch:, io:)
      new(batch: batch, io: io).call
    end

    def initialize(batch:, io:)
      @batch = batch
      @io = io
    end

    def call
      content = @io.respond_to?(:read) ? @io.read : @io.to_s
      content = content.dup.force_encoding("UTF-8").sub(/\A\xEF\xBB\xBF/, "")

      format = StatementParsers::Detector.detect(content)

      case format
      when :csv
        reconcile_csv(content, format)
      when :mt940
        txns = StatementParsers::Mt940Parser.parse(content)
        apply_transactions(txns, format)
      when :camt053
        txns = StatementParsers::Camt053Parser.parse(content)
        apply_transactions(txns, format)
      else
        raise ArgumentError, "Unknown statement format. Expected CSV, MT940 (:61: tags), or CAMT.053 XML."
      end
    end

    private

    # --- CSV path: our own template with reference,status,bank_txn_ref,failure_reason ---
    def reconcile_csv(content, format)
      csv = CSV.parse(content, headers: true, header_converters: ->(h) { h.to_s.strip.downcase.gsub(/\s+/, "_") })
      missing = %w[reference status] - csv.headers.compact
      raise ArgumentError, "Missing required columns: #{missing.join(', ')}" if missing.any?

      matched = 0
      unmatched = []
      errors = []

      csv.each_with_index do |row, idx|
        line_no = idx + 2
        ref = row["reference"].to_s.strip
        next if ref.blank?

        line = @batch.lines.find_by(reference: ref)
        if line.nil?
          unmatched << "Row #{line_no}: reference '#{ref}' not found in this batch."
          next
        end

        st = row["status"].to_s.strip.downcase
        txn = row["bank_txn_ref"].to_s.strip.presence

        if %w[paid success completed].include?(st)
          line.update!(status: "paid", bank_txn_ref: txn, paid_at: Time.current, failure_reason: nil)
          Payslip.where(id: line.payslip_id).update_all(status: "paid", updated_at: Time.current)
          matched += 1
        elsif %w[failed rejected returned error].include?(st)
          reason = row["failure_reason"].to_s.strip.presence || "Bank rejected payment"
          line.update!(status: "failed", bank_txn_ref: txn, failure_reason: reason)
          Payslip.where(id: line.payslip_id).update_all(status: "failed", updated_at: Time.current)
          matched += 1
        else
          errors << "Row #{line_no}: unknown status '#{st}'."
        end
      end

      recompute_batch_status!
      Result.new(matched: matched, unmatched: unmatched, errors: errors, format: format)
    end

    # --- MT940 / CAMT.053 path: direction semantics from OUR account's point of view ---
    # Debit on our account = money left us → payment succeeded (paid)
    # Credit on our account = money came back → payment returned
    def apply_transactions(txns, format)
      matched = 0
      unmatched = []
      errors = []

      txns.each do |txn|
        ref = txn[:reference].to_s.strip
        if ref.blank?
          errors << "Transaction without reference — skipped."
          next
        end

        line = @batch.lines.find_by(reference: ref)
        if line.nil?
          unmatched << "Reference '#{ref}' not found in this batch."
          next
        end

        bank_ref = txn[:bank_txn_ref].presence || "TXN-#{SecureRandom.hex(4).upcase}"
        occurred = txn[:value_date] ? Time.zone.parse(txn[:value_date].to_s) : Time.current

        case txn[:direction]
        when "debit"
          line.update!(status: "paid", bank_txn_ref: bank_ref, paid_at: occurred, failure_reason: nil)
          Payslip.where(id: line.payslip_id).update_all(status: "paid", updated_at: Time.current)
        when "credit"
          reason = txn[:raw_info].presence || "Payment returned / reversed"
          line.update!(status: "returned", bank_txn_ref: bank_ref, failure_reason: reason)
          Payslip.where(id: line.payslip_id).update_all(status: "failed", updated_at: Time.current)
        else
          errors << "Unknown direction '#{txn[:direction]}' for reference '#{ref}'."
        end

        matched += 1
      end

      recompute_batch_status!
      Result.new(matched: matched, unmatched: unmatched, errors: errors, format: format)
    end

    def recompute_batch_status!
      lines = @batch.lines.reload
      total = lines.count
      paid  = lines.where(status: "paid").count
      failed = lines.where(status: %w[failed returned]).count

      if paid == total && total > 0
        @batch.update!(status: "paid")
      elsif failed == total && total > 0
        @batch.update!(status: "failed")
      elsif paid + failed > 0
        @batch.update!(status: "partially_paid")
      end
    end
  end
end

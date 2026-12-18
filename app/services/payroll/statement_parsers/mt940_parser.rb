module Payroll
  module StatementParsers
    # Parses SWIFT MT940 statements. Extracts :61: (statement line), optional
    # continuation lines that follow it, and :86: (information to account owner).
    #
    # The reference we care about (`PAY-{run}-{payslip}` or `PAY-...-R{n}`) is
    # usually injected into :86: or a continuation line. We prefer that pattern
    # over the SWIFT-native customer reference on the :61: line, which is
    # typically "NONREF".
    class Mt940Parser
      TXN_REGEX = /^:61:(\d{6})(\d{4})?(C|D|RC|RD)([A-Z])?(\d+(?:,\d+)?)N([A-Z0-9]{3})([^\/\n]{1,16})(?:\/\/([^\n]+))?$/
      PAY_REF_REGEX = /\bPAY-\d+-\d+(?:-R\d+)?\b/

      def self.parse(content)
        new(content).parse
      end

      def initialize(content)
        @content = content.to_s
      end

      def parse
        lines = @content.split(/\r?\n/)
        transactions = []
        current = nil
        in_86 = false

        lines.each do |line|
          line = line.strip
          next if line.empty?

          if line.start_with?(":61:")
            transactions << current if current
            current = parse_61_line(line)
            in_86 = false
          elsif line.start_with?(":86:") && current
            info = line.sub(/^:86:/, "").strip
            current[:raw_info] = [current[:raw_info], info].compact.join(" ").strip
            in_86 = true
          elsif !line.start_with?(":") && current
            if in_86
              # Continuation of :86:
              current[:raw_info] = [current[:raw_info], line].compact.join(" ").strip
            else
              # Continuation of :61:
              current[:continuation] << line
            end
          else
            # Any other tag (:20:, :25:, :60F:, :62F:, ...) resets :86: state
            in_86 = false
          end
        end
        transactions << current if current

        # Prefer our PAY-* reference when present in continuation lines or :86:
        transactions.compact.each do |txn|
          next if txn[:reference].to_s.match?(PAY_REF_REGEX)

          candidates = Array(txn[:continuation]) + [txn[:raw_info]]
          candidates.compact.each do |text|
            if (m = text.to_s.match(PAY_REF_REGEX))
              txn[:reference] = m[0]
              break
            end
          end
        end

        transactions.compact
      end

      private

      def parse_61_line(line)
        if match = TXN_REGEX.match(line)
          date_str  = match[1]
          dir_flag  = match[3]
          amount_str = match[5].tr(",", ".")
          ref = match[7].to_s.strip
          bank_ref = match[8].to_s.strip.presence

          direction = case dir_flag
                      when "D", "RD" then "debit"
                      when "C", "RC" then "credit"
                      else "debit"
                      end

          {
            reference: ref,
            amount: BigDecimal(amount_str),
            direction: direction,
            value_date: parse_yy_mm_dd(date_str),
            bank_txn_ref: bank_ref,
            raw_info: nil,
            continuation: []
          }
        end
      rescue ArgumentError
        nil
      end

      def parse_yy_mm_dd(str)
        year  = str[0, 2].to_i
        month = str[2, 2].to_i
        day   = str[4, 2].to_i
        year += (year >= 70 ? 1900 : 2000)
        Date.new(year, month, day)
      rescue ArgumentError
        nil
      end
    end
  end
end

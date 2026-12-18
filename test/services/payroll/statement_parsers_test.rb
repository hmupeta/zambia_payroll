require "test_helper"

class Payroll::StatementParsersTest < ActiveSupport::TestCase
  MT940_SAMPLE = <<~MT
    :20:STMT20261231
    :25:0123456789
    :28C:1/1
    :60F:C261231ZMW10000,00
    :61:261231D4700,00NTRFNONREF//BANKTXN001
    PAY-1-1
    :86:PAY-1-1 SALARY DEC 2026
    :61:261231D4700,00NTRFNONREF//BANKTXN002
    PAY-1-2
    :61:261231C4700,00NTRFNONREF//BANKTXN003
    PAY-1-3
    :86:RETURNED - ACCOUNT CLOSED
    :62F:C261231ZMW10000,00
    -
  MT

  CAMT_SAMPLE = <<~XML
    <?xml version="1.0" encoding="UTF-8"?>
    <Document xmlns="urn:iso:std:iso:20022:tech:xsd:camt.053.001.08">
      <BkToCstmrStmt>
        <Stmt>
          <Id>STMT1</Id>
          <Ntry>
            <NtryRef>NTR001</NtryRef>
            <Amt Ccy="ZMW">4700.00</Amt>
            <CdtDbtInd>DBIT</CdtDbtInd>
            <Sts>BOOK</Sts>
            <ValDt><Dt>2026-12-31</Dt></ValDt>
            <NtryDtls>
              <TxDtls>
                <Refs><EndToEndId>PAY-1-1</EndToEndId></Refs>
                <RmtInf><Ustrd>SALARY DEC 2026</Ustrd></RmtInf>
              </TxDtls>
            </NtryDtls>
          </Ntry>
          <Ntry>
            <NtryRef>NTR002</NtryRef>
            <Amt Ccy="ZMW">4700.00</Amt>
            <CdtDbtInd>CRDT</CdtDbtInd>
            <Sts>BOOK</Sts>
            <ValDt><Dt>2026-12-31</Dt></ValDt>
            <NtryDtls>
              <TxDtls>
                <Refs><EndToEndId>PAY-1-2</EndToEndId></Refs>
                <RmtInf><Ustrd>RETURNED</Ustrd></RmtInf>
              </TxDtls>
            </NtryDtls>
          </Ntry>
        </Stmt>
      </BkToCstmrStmt>
    </Document>
  XML

  test "detects MT940" do
    assert_equal :mt940, Payroll::StatementParsers::Detector.detect(MT940_SAMPLE)
  end

  test "detects CAMT.053" do
    assert_equal :camt053, Payroll::StatementParsers::Detector.detect(CAMT_SAMPLE)
  end

  test "detects CSV" do
    csv = "reference,status,bank_txn_ref,failure_reason\nPAY-1-1,paid,TXN1,\n"
    assert_equal :csv, Payroll::StatementParsers::Detector.detect(csv)
  end

  test "MT940 parser extracts debits and credits with references" do
    txns = Payroll::StatementParsers::Mt940Parser.parse(MT940_SAMPLE)
    assert_equal 3, txns.size

    paid = txns[0]
    assert_equal "PAY-1-1", paid[:reference]
    assert_equal "debit", paid[:direction]
    assert_equal BigDecimal("4700.0"), paid[:amount]
    assert_equal "BANKTXN001", paid[:bank_txn_ref]
    assert_equal Date.new(2026, 12, 31), paid[:value_date]

    returned = txns[2]
    assert_equal "PAY-1-3", returned[:reference]
    assert_equal "credit", returned[:direction]
    assert_match(/RETURNED/, returned[:raw_info])
  end

  test "CAMT.053 parser extracts entries" do
    txns = Payroll::StatementParsers::Camt053Parser.parse(CAMT_SAMPLE)
    assert_equal 2, txns.size

    assert_equal "PAY-1-1", txns[0][:reference]
    assert_equal "debit", txns[0][:direction]
    assert_equal BigDecimal("4700.0"), txns[0][:amount]

    assert_equal "PAY-1-2", txns[1][:reference]
    assert_equal "credit", txns[1][:direction]
  end
end

require "prawn"
require "prawn/table"

module Hr
  class EmploymentCodeDocument
    TEMPLATES = {
      "contract_permanent"     => "Contract of Employment (Permanent)",
      "certificate_of_service" => "Certificate of Service (Section 60)",
      "notice_of_termination"  => "Notice of Termination (Section 52)",
      "redundancy_notice"      => "Notice of Redundancy (Section 55)",
      "maternity_notice"       => "Maternity Notification (Section 33)"
    }.freeze

    def self.call(employee, tenant, template)
      new(employee, tenant, template).call
    end

    def initialize(employee, tenant, template)
      @employee = employee
      @tenant = tenant
      @template = template
    end

    def call
      raise "Unknown template '#{@template}'" unless TEMPLATES.key?(@template)

      Prawn::Document.new(page_size: "A4", margin: 48) do |pdf|
        pdf.text @tenant.name, size: 14, style: :bold
        pdf.text "TPIN: #{@tenant.tpin.presence || '—'}", size: 9
        pdf.move_down 6
        pdf.stroke_horizontal_rule
        pdf.move_down 14
        send(@template, pdf)
        pdf.move_down 30
        pdf.text "Signed for #{@tenant.name}: ________________________", size: 9
        pdf.text "Date: #{Date.current.strftime('%d %B %Y')}", size: 9
      end.render
    end

    private

    def contract_permanent(pdf)
      pdf.text "CONTRACT OF EMPLOYMENT (PERMANENT)", size: 13, style: :bold, align: :center
      pdf.move_down 14

      pdf.text "This contract is made on #{Date.current.strftime('%d %B %Y')} between:", size: 10
      pdf.text "#{@tenant.name} (Employer) and #{@employee.full_name}, NRC #{@employee.nrc} (Employee).", size: 10
      pdf.move_down 10

      pdf.text "1. Position & Start Date", style: :bold, size: 10
      pdf.text "#{@employee.job_title.presence || @employee.nature_of_employment.to_s.humanize} · commencing #{@employee.hire_date}.", size: 10
      pdf.move_down 8

      pdf.text "2. Remuneration", style: :bold, size: 10
      pdf.text "Basic salary: ZMW #{@employee.basic_salary.to_f.round(2)} per month, paid on or before the last working day of each month.", size: 10
      pdf.move_down 8

      pdf.text "3. Statutory Deductions", style: :bold, size: 10
      pdf.text "The employee will be registered with NAPSA (5% capped), NHIMA (1% basic), and ZRA for PAYE. The employer contributes to WCFCB and SDL per the Employment Code Act 2019.", size: 10
      pdf.move_down 8

      pdf.text "4. Leave & Termination", style: :bold, size: 10
      pdf.text "Annual leave accrues at 2 days per month (Employment Code Act 2019 s.36). Notice and severance are as per ss.52 and 54 of the Act.", size: 10
    end

    def certificate_of_service(pdf)
      pdf.text "CERTIFICATE OF SERVICE", size: 13, style: :bold, align: :center
      pdf.text "(Employment Code Act 2019, Section 60)", size: 9, align: :center
      pdf.move_down 14

      pdf.text "This is to certify that #{@employee.full_name} (NRC #{@employee.nrc}) was employed by #{@tenant.name} from #{@employee.hire_date} to #{(@employee.termination_date || Date.current)} as #{@employee.job_title.presence || 'employee'} (#{@employee.nature_of_employment.to_s.humanize.downcase}).", size: 10
      pdf.move_down 10

      pdf.text "The employee has fulfilled their obligations under the contract and leaves in good standing. All statutory deductions (NAPSA, NHIMA, PAYE) have been remitted for the period of employment.", size: 10
    end

    def notice_of_termination(pdf)
      pdf.text "NOTICE OF TERMINATION", size: 13, style: :bold, align: :center
      pdf.text "(Employment Code Act 2019, Section 52)", size: 9, align: :center
      pdf.move_down 14

      pdf.text "To: #{@employee.full_name}", size: 10
      pdf.text "NRC: #{@employee.nrc}", size: 10
      pdf.move_down 10

      pdf.text "This letter serves as formal notice that your employment with #{@tenant.name} will terminate effective #{(@employee.termination_date || Date.current).strftime('%d %B %Y')}.", size: 10
      pdf.move_down 8

      pdf.text "Your final dues — including any accrued leave, severance pay (25% of basic earned per s.54, where applicable), and unpaid salary — will be processed with the next payroll run.", size: 10
    end

    def redundancy_notice(pdf)
      pdf.text "NOTICE OF REDUNDANCY", size: 13, style: :bold, align: :center
      pdf.text "(Employment Code Act 2019, Section 55)", size: 9, align: :center
      pdf.move_down 14

      pdf.text "To: #{@employee.full_name}, NRC #{@employee.nrc}", size: 10
      pdf.move_down 10

      pdf.text "Following a review of operations, your position as #{@employee.job_title.presence || 'employee'} at #{@tenant.name} has been identified as redundant with effect from #{(@employee.termination_date || Date.current).strftime('%d %B %Y')}.", size: 10
      pdf.move_down 8

      pdf.text "You are entitled to severance pay calculated at not less than 25% of your basic pay earned during your period of service, in accordance with s.54 of the Employment Code Act 2019.", size: 10
    end

    def maternity_notice(pdf)
      pdf.text "MATERNITY NOTIFICATION", size: 13, style: :bold, align: :center
      pdf.text "(Employment Code Act 2019, Section 33)", size: 9, align: :center
      pdf.move_down 14

      pdf.text "To: #{@employee.full_name}, NRC #{@employee.nrc}", size: 10
      pdf.move_down 10

      pdf.text "This is to acknowledge your maternity notification dated #{Date.current.strftime('%d %B %Y')}. Under s.33 of the Employment Code Act 2019, you are entitled to 120 days of maternity leave on full pay, subject to the statutory requirements including a qualified medical practitioner's certification.", size: 10
    end
  end
end

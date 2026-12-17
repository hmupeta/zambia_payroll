module Admin
  class PayeBandsController < BaseController
    def index
      @effective_groups = PayeBand.order(effective_from: :desc, band_order: :asc).group_by(&:effective_from)
    end

    def new
      @effective_from = params[:effective_from].present? ? Date.parse(params[:effective_from]) : Date.current
      @bands = [
        { band_order: 1, lower_bound: 0,     upper_bound: 5_100, rate: 0.00 },
        { band_order: 2, lower_bound: 5_100, upper_bound: 7_100, rate: 0.20 },
        { band_order: 3, lower_bound: 7_100, upper_bound: 9_200, rate: 0.30 },
        { band_order: 4, lower_bound: 9_200, upper_bound: nil,   rate: 0.37 }
      ]
    end

    def create
      effective = Date.parse(params[:effective_from])
      bands = params[:bands].values

      # Close previous open bands the day before the new effective date
      PayeBand.where(effective_to: nil).where("effective_from < ?", effective).update_all(effective_to: effective - 1.day)

      bands.each do |b|
        PayeBand.create!(
          band_order: b[:band_order].to_i,
          lower_bound: b[:lower_bound].to_d,
          upper_bound: b[:upper_bound].presence&.to_d,
          rate: b[:rate].to_d,
          effective_from: effective
        )
      end

      redirect_to admin_paye_bands_path, notice: "PAYE bands saved for effective #{effective}."
    rescue StandardError => e
      redirect_to new_admin_paye_band_path, alert: "Error saving bands: #{e.message}"
    end
  end
end

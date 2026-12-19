module ApplicationHelper
  def show_sidebar?
    return false if controller_name == "landing"
    return false if controller_path.start_with?("webhooks/")
    return false unless current_user.present? || current_employee.present?
    true
  end

  def nav_active?(controller)
    controller_name.to_s == controller.to_s
  end

  def sidebar_theme_bg
    controller_path.start_with?("my/") ? "bg-emerald-950" : "bg-indigo-950"
  end
end

module ApplicationHelper
  def sidebar_nav_items
    [
      { label: "Overview", path: root_path, active: controller_name == "dashboard" && action_name == "show" },
      { label: "Markets", path: markets_path, active: controller_name == "markets" },
      { label: "Opportunities", path: opportunities_path, active: controller_name == "opportunities" && !history_page? },
      { label: "History", path: opportunities_path(history: true), active: history_page? },
      { label: "Simulations", path: simulations_path, active: controller_name == "simulations" },
      { label: "Settings", path: settings_path, active: controller_name == "dashboard" && action_name == "settings" }
    ]
  end

  def history_page?
    controller_name == "opportunities" && params[:history].present?
  end

  def format_amount(value, currency)
    return "&mdash;".html_safe if value.nil?

    "#{value.to_s('F')} #{currency}"
  end

  def format_roi(value)
    return "&mdash;".html_safe if value.nil?

    "#{format('%.4f', value)}%"
  end

  def roi_class(value)
    return "" if value.nil?

    value.positive? ? "positive" : "negative"
  end

  def status_class(status)
    case status
    when "profitable", "completed" then "badge badge-positive"
    when "stale_data", "insufficient_liquidity" then "badge badge-warning"
    else "badge badge-negative"
    end
  end
end

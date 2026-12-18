module ApplicationHelper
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
    when "profitable", "completed" then "fresh"
    when "unprofitable" then "aging"
    else "stale"
    end
  end
end

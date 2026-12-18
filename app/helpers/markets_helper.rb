module MarketsHelper
  def format_price(value)
    return "&mdash;".html_safe if value.nil?

    value.to_s("F")
  end

  def freshness_label(captured_at)
    "#{((Time.current - captured_at).to_i)}s ago"
  end

  def freshness_class(captured_at)
    age = Time.current - captured_at
    if age > 120
      "badge badge-negative"
    elsif age > 30
      "badge badge-warning"
    else
      "badge badge-positive"
    end
  end
end

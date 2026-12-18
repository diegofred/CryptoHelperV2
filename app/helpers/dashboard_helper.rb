module DashboardHelper
  def data_status_label
    case @stats.market_data_status
    when :live then "live (WebSocket)"
    when :rest_fallback then "REST fallback"
    else "disconnected"
    end
  end

  def data_status_class
    case @stats.market_data_status
    when :live then "fresh"
    when :rest_fallback then "aging"
    else "stale"
    end
  end
end

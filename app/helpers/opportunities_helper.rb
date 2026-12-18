module OpportunitiesHelper
  def final_currency(opportunity)
    path = opportunity.cycle["nodes"] || opportunity.cycle["path"]
    path.last
  end
end

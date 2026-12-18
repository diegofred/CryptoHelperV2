require "rails_helper"

RSpec.describe "Application shell navigation", type: :request do
  def nav_items
    {
      "Overview" => root_path,
      "Markets" => markets_path,
      "Opportunities" => opportunities_path,
      "History" => opportunities_path(history: true),
      "Simulations" => simulations_path,
      "Settings" => settings_path
    }
  end

  it "renders the six sidebar destinations on every page" do
    nav_items.each_value do |path|
      get path

      expect(response).to have_http_status(:ok)
      nav_items.each_key do |label|
        expect(response.body).to include(label)
      end
    end
  end

  it "renders the mobile top bar with all six destinations" do
    get markets_path

    doc = Nokogiri::HTML(response.body)
    mobile_nav = doc.css("nav[aria-label='Mobile'] a")
    expect(mobile_nav.map { |a| a.text.strip }).to eq(nav_items.keys)
    expect(mobile_nav.map { |a| a[:href] }).to eq(nav_items.values)
  end

  it "highlights the current page in the navigation" do
    nav_items.each do |label, path|
      get path

      doc = Nokogiri::HTML(response.body)
      active_links = doc.css("nav[aria-label='Main'] a[aria-current='page']")
      expect(active_links.map { |a| a.text.strip }).to eq([ label ]), "expected #{label} active on #{path}"
    end
  end

  it "highlights History when viewing the history view" do
    get opportunities_path(history: true)

    doc = Nokogiri::HTML(response.body)
    expect(doc.css("nav[aria-label='Main'] a[aria-current='page']").map { |a| a.text.strip }).to eq([ "History" ])
  end
end

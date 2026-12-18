require "rails_helper"

# Convention guard: financial calculations must use BigDecimal, never Float.
# See poc.md §2.3 — "Never use Float for financial calculations."
#
# This lint spec scans domain code for float literals (e.g. `0.8`, `1e-3`)
# and Float conversions (`to_f`). Use BigDecimal("...") / d("...") instead.
RSpec.describe "No Float usage in financial domain code", type: :lint do
  FLOAT_LITERAL = /\b\d+\.\d+\b|\b\d+[eE][-+]?\d+\b/
  FLOAT_CONVERSION = /\bto_f\b/

  SCANNED_PATHS = %w[
    app/models
    app/services
    app/lib
    app/jobs
  ].freeze

  def ruby_files
    SCANNED_PATHS.flat_map { |path| Rails.root.glob("#{path}/**/*.rb") }
  end

  def violations(file)
    content = File.read(file)
    content.lines.each_with_index.filter_map do |line, index|
      next if line.strip.start_with?("#")

      # String literals (e.g. ENV defaults "0.0") are not float usage.
      code = line.gsub(/(["']).*?\1/, '""')
      next unless code.match?(FLOAT_LITERAL) || code.match?(FLOAT_CONVERSION)

      "#{file}:#{index + 1} #{line.strip}"
    end
  end

  it "contains no float literals or to_f calls" do
    offenders = ruby_files.flat_map { |file| violations(file) }

    expect(offenders).to be_empty, <<~MSG
      Float detected in financial domain code:
        #{offenders.join("\n  ")}

      Use BigDecimal built from strings instead (e.g. BigDecimal("0.8")).
      If a line is a false positive, restructure it or add an inline comment
      on its own line and adjust this guard.
    MSG
  end
end

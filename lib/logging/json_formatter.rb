require "logger"
require "json"

module Logging
  # Emits one JSON object per line. Accepts a String message or a Hash
  # payload (merged into the event). Used in production; development keeps
  # the default readable formatter.
  class JSONFormatter < ::Logger::Formatter
    def call(severity, time, progname, msg)
      event = {
        severity: severity,
        time: time.utc.iso8601(3),
        process: $PROCESS_ID
      }
      event[:progname] = progname if progname.present?

      if msg.is_a?(Hash)
        event.merge!(msg.transform_keys(&:to_sym))
      else
        event[:message] = msg2str(msg)
      end

      "#{JSON.generate(event)}\n"
    end
  end
end

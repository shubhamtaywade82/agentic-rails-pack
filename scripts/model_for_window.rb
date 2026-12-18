#!/usr/bin/env ruby
# frozen_string_literal: true

# Prints the model id to use for the current pricing window.
#
# Convention:
#   OLLAMA_MODEL            -> model used during peak hours (12:00-18:00 UTC weekdays)
#   OLLAMA_MODEL_OFF_PEAK   -> model used off-peak (discounted rates, defaults to OLLAMA_MODEL)
#
# Falls back to OLLAMA_MODEL when no off-peak override is configured, so the
# helper is safe to call unconditionally.
peak_model = ENV.fetch("OLLAMA_MODEL", "beam")
off_peak_model = ENV.fetch("OLLAMA_MODEL_OFF_PEAK", peak_model)

off_peak = if ARGV.include?("--force-off-peak")
             true
           elsif ARGV.include?("--force-peak")
             false
           else
             now = Time.now.utc
             weekday = now.wday.between?(1, 5)
             weekday ? (now.hour < 12 || now.hour >= 18) : true
           end

puts off_peak ? off_peak_model : peak_model

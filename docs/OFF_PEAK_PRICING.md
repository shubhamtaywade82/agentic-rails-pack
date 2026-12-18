# Off-peak pricing and scheduling

Ollama Cloud applies discounted rates during off-peak windows:

- Weekdays: outside 12:00-18:00 UTC (before 12:00 or after 18:00)
- Weekends: all day

Models with an "(Off-Peak)" tier (e.g. `deepseek-v4.1-flash`,
`deepseek-v4-pro`) are charged roughly half during these windows.

## What this repository does

1. **CI cron schedules** are placed in off-peak windows. See
   `.github/workflows/` (`ai-scan`, `ai-improve`, `skill-autofix`,
   `skill-review`, `framework-drift-watch`, `recorded-campaign`).
2. **Off-peak gate** (`scripts/off_peak_window.rb`) runs at the start of
   scheduled AI jobs and fails fast if a run somehow lands in peak hours,
   so we never pay peak rates for batch work.
3. **Model selection** (`scripts/model_for_window.rb`) picks
   `OLLAMA_MODEL_OFF_PEAK` (defaulting to `OLLAMA_MODEL`) during off-peak
   windows, letting heavy workloads use discounted models automatically.

## Conventions for other repositories

- Set `OLLAMA_MODEL` for peak-hour usage and `OLLAMA_MODEL_OFF_PEAK` for the
  discounted model (e.g. `deepseek-v4.1-flash`).
- Schedule expensive AI jobs with cron in off-peak windows and add the gate:
  `ruby scripts/off_peak_window.rb --exit`.
- Use `ruby scripts/model_for_window.rb` to resolve the model id in scripts.

## Helpers

```bash
ruby scripts/off_peak_window.rb            # "off-peak" | "peak"
ruby scripts/off_peak_window.rb --json     # machine-readable
ruby scripts/off_peak_window.rb --exit     # exit 0 off-peak, 1 peak
ruby scripts/model_for_window.rb           # prints selected model id
```

# MT5 Candle History Exporter

MetaTrader 5 utility script for exporting OHLCV candle history from the current chart symbol to CSV files.

The script is intended for trading research, backtesting preparation, spreadsheet analysis, Python workflows, and AI-assisted review of historical candle data.

## Features

- Exports candle data from the current MetaTrader 5 chart symbol.
- Supports multiple MetaTrader 5 timeframes, including minute, hourly, daily, weekly, and monthly periods.
- Allows configurable start and end dates.
- Can include time, open, high, low, close, volume, spread, and day-of-week columns.
- Can save output in the local terminal `MQL5/Files` folder or in the common MetaTrader files folder.
- Includes optional filtering to reduce mixed-timeframe rows when inconsistent broker history is detected.
- Prints progress while exporting larger datasets.

## Use Cases

- Preparing OHLCV data for backtesting.
- Exporting market history for Python or spreadsheet analysis.
- Reviewing broker candle data across different timeframes.
- Building research datasets for trading strategy validation.
- Creating CSV inputs for reporting or AI-assisted analysis workflows.

## Requirements

- MetaTrader 5.
- Basic familiarity with the MetaTrader 5 data folder and script installation.
- Historical data loaded from the broker for the symbol and timeframes you want to export.

## Installation

1. Open MetaTrader 5.
2. Go to `File > Open Data Folder`.
3. Open `MQL5/Scripts`.
4. Copy `Candle_History_Exporter.mq5` into that folder.
5. Open MetaEditor.
6. Compile the script.
7. Restart MetaTrader 5 or refresh the Navigator panel if needed.

## Usage

1. Open a chart for the symbol you want to export.
2. In the Navigator panel, run `Candle_History_Exporter` from the Scripts section.
3. Configure the date range and selected timeframes.
4. Choose whether to save files in the local terminal files folder or the common MetaTrader files folder.
5. Run the script.
6. Check the selected output folder for the generated CSV files.

## Output

CSV files include the selected columns. A typical output may include:

```csv
time,open,high,low,close,volume,spread,day_of_week
2026.01.02 10:00,1.23456,1.23500,1.23390,1.23420,1200,15,5
```

The exact columns depend on the script inputs selected before export.

## Notes And Limitations

- This tool does not provide trading signals.
- This tool does not guarantee trading performance.
- Export quality depends on the historical data available from your broker.
- For deeper history, load broker data first on a higher timeframe such as D1.
- CSV output is intended for research and analysis, not for live trade execution.

## Author

Fabrizio Battaglini

- MQL5 profile: <https://www.mql5.com/en/users/fbattaglini>

## License

This project is released under the MIT License. See `LICENSE` for details.

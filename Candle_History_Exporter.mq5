//+------------------------------------------------------------------+
//|                                      Candle_History_Exporter.mq5 |
//|                                      Copyright Fabrizio Battaglini |
//|                                                                  |
//| Exports OHLCV candle history from the current chart symbol to    |
//| CSV files for selected MetaTrader 5 timeframes.                  |
//+------------------------------------------------------------------+
#property copyright "Fabrizio Battaglini"
#property version   "1.11"
#property strict
#property script_show_inputs
#property description "Exports OHLCV candle history plus spread from the current symbol to CSV files."
#property description "For deeper history, load broker data first on a high timeframe such as D1."

input group "Date Range"
input datetime InpStartDate = D'2020.01.01 00:00:00'; // Start date
input bool     InpUseCurrentTimeAsEndDate = true; // Use the current server time as the default end date
input datetime InpCustomEndDate = D'2026.12.31 23:59:59'; // Used only if current server time is disabled

input group "Minute Timeframes"
input bool InpExportM1   = false; // Export M1
input bool InpExportM2   = false; // Export M2
input bool InpExportM3   = false; // Export M3
input bool InpExportM4   = false; // Export M4
input bool InpExportM5   = false; // Export M5
input bool InpExportM6   = false; // Export M6
input bool InpExportM10  = false; // Export M10
input bool InpExportM12  = false; // Export M12
input bool InpExportM15  = true;  // Export M15
input bool InpExportM20  = false; // Export M20
input bool InpExportM30  = false; // Export M30

input group "Hourly Timeframes"
input bool InpExportH1   = false; // Export H1
input bool InpExportH2   = false; // Export H2
input bool InpExportH3   = false; // Export H3
input bool InpExportH4   = false; // Export H4
input bool InpExportH6   = false; // Export H6
input bool InpExportH8   = false; // Export H8
input bool InpExportH12  = false; // Export H12

input group "Daily, Weekly and Monthly"
input bool InpExportD1   = false; // Export D1
input bool InpExportW1   = false; // Export W1
input bool InpExportMN1  = false; // Export MN1

input group "Output"
input bool InpUseCommonFilesFolder = false; // Save files in the Common Files folder
input bool InpPostProcessMixedHistory = true; // Filter mixed-timeframe rows when detected
input int  InpProgressStepPercent = 10; // Progress print step, in percent

input group "Columns"
input bool InpIncludeTime      = true; // Export time
input bool InpIncludeOpen      = true; // Export open
input bool InpIncludeHigh      = true; // Export high
input bool InpIncludeLow       = true; // Export low
input bool InpIncludeClose     = true; // Export close
input bool InpIncludeVolume    = true; // Export volume
input bool InpIncludeSpread    = true; // Export spread
input bool InpIncludeDayOfWeek = true; // Export day_of_week (0=Sunday ... 6=Saturday)

datetime g_effectiveEndDate = 0;

datetime ResolveEndDate()
{
   if(InpUseCurrentTimeAsEndDate)
      return TimeCurrent();

   return InpCustomEndDate;
}

void ShowProgress(const string title, const string details = "")
{
   string text = "Candle History Exporter\n" + title;
   if(details != "")
      text += "\n" + details;

   Comment(text);
   ChartRedraw(0);
}

//+------------------------------------------------------------------+
//| Convert timeframe enum to a readable suffix                      |
//+------------------------------------------------------------------+
string TimeframeName(const ENUM_TIMEFRAMES timeframe)
{
   switch(timeframe)
   {
      case PERIOD_M1:  return "M1";
      case PERIOD_M2:  return "M2";
      case PERIOD_M3:  return "M3";
      case PERIOD_M4:  return "M4";
      case PERIOD_M5:  return "M5";
      case PERIOD_M6:  return "M6";
      case PERIOD_M10: return "M10";
      case PERIOD_M12: return "M12";
      case PERIOD_M15: return "M15";
      case PERIOD_M20: return "M20";
      case PERIOD_M30: return "M30";
      case PERIOD_H1:  return "H1";
      case PERIOD_H2:  return "H2";
      case PERIOD_H3:  return "H3";
      case PERIOD_H4:  return "H4";
      case PERIOD_H6:  return "H6";
      case PERIOD_H8:  return "H8";
      case PERIOD_H12: return "H12";
      case PERIOD_D1:  return "D1";
      case PERIOD_W1:  return "W1";
      case PERIOD_MN1: return "MN1";
      default:         return EnumToString(timeframe);
   }
}

string OutputFolderText()
{
   if(InpUseCommonFilesFolder)
      return TerminalInfoString(TERMINAL_COMMONDATA_PATH) + "\\Files\\";

   return TerminalInfoString(TERMINAL_DATA_PATH) + "\\MQL5\\Files\\";
}

int FileOpenFlags()
{
   int flags = FILE_WRITE | FILE_TXT | FILE_ANSI;
   if(InpUseCommonFilesFolder)
      flags |= FILE_COMMON;

   return flags;
}

int FileReadFlags()
{
   int flags = FILE_READ | FILE_TXT | FILE_ANSI;
   if(InpUseCommonFilesFolder)
      flags |= FILE_COMMON;

   return flags;
}

int SelectedColumnCount()
{
   int columns = 0;
   if(InpIncludeTime)
      columns++;
   if(InpIncludeOpen)
      columns++;
   if(InpIncludeHigh)
      columns++;
   if(InpIncludeLow)
      columns++;
   if(InpIncludeClose)
      columns++;
   if(InpIncludeVolume)
      columns++;
   if(InpIncludeSpread)
      columns++;
   if(InpIncludeDayOfWeek)
      columns++;

   return columns;
}

void AppendCsvValue(string &line,
                    const string value)
{
   if(line != "")
      line += ",";

   line += value;
}

string BuildCsvHeader()
{
   string line = "";

   if(InpIncludeTime)
      AppendCsvValue(line, "time");
   if(InpIncludeOpen)
      AppendCsvValue(line, "open");
   if(InpIncludeHigh)
      AppendCsvValue(line, "high");
   if(InpIncludeLow)
      AppendCsvValue(line, "low");
   if(InpIncludeClose)
      AppendCsvValue(line, "close");
   if(InpIncludeVolume)
      AppendCsvValue(line, "volume");
   if(InpIncludeSpread)
      AppendCsvValue(line, "spread");
   if(InpIncludeDayOfWeek)
      AppendCsvValue(line, "day_of_week");

   return line;
}

void WriteCsvHeader(const int handle)
{
   FileWriteString(handle, BuildCsvHeader() + "\r\n");
}

int DayOfWeekValue(const datetime timeValue)
{
   MqlDateTime dateParts;
   TimeToStruct(timeValue, dateParts);
   return dateParts.day_of_week;
}

string BuildCsvRow(const datetime timeValue,
                   const double openValue,
                   const double highValue,
                   const double lowValue,
                   const double closeValue,
                   const long volumeValue,
                   const int spreadValue)
{
   string line = "";

   if(InpIncludeTime)
      AppendCsvValue(line, TimeToString(timeValue, TIME_DATE | TIME_SECONDS));
   if(InpIncludeOpen)
      AppendCsvValue(line, DoubleToString(openValue, _Digits));
   if(InpIncludeHigh)
      AppendCsvValue(line, DoubleToString(highValue, _Digits));
   if(InpIncludeLow)
      AppendCsvValue(line, DoubleToString(lowValue, _Digits));
   if(InpIncludeClose)
      AppendCsvValue(line, DoubleToString(closeValue, _Digits));
   if(InpIncludeVolume)
      AppendCsvValue(line, IntegerToString(volumeValue));
   if(InpIncludeSpread)
      AppendCsvValue(line, IntegerToString(spreadValue));
   if(InpIncludeDayOfWeek)
      AppendCsvValue(line, IntegerToString(DayOfWeekValue(timeValue)));

   return line;
}

string SanitizeCsvLine(string line)
{
   StringReplace(line, "\r", "");
   return line;
}

void WriteCsvRow(const int handle,
                 const datetime timeValue,
                 const double openValue,
                 const double highValue,
                 const double lowValue,
                 const double closeValue,
                 const long volumeValue,
                 const int spreadValue)
{
   FileWriteString(handle,
                   BuildCsvRow(timeValue, openValue, highValue, lowValue,
                               closeValue, volumeValue, spreadValue) + "\r\n");
}

//+------------------------------------------------------------------+
//| Removes initial rows with an incorrect timeframe spacing pattern |
//+------------------------------------------------------------------+
int FilterMixedHistoryRows(const string filename,
                           const long timeframeSeconds,
                           const string timeframeLabel)
{
   if(!InpPostProcessMixedHistory)
      return 0;

   if(!InpIncludeTime)
   {
      Print("[", timeframeLabel, "] Post-process skipped because the time column is disabled.");
      return 0;
   }

   if(timeframeSeconds <= 300)
      return 0;

   if(timeframeSeconds >= 86400)
      return 0;

   long lowerThreshold;
   long upperThreshold;

   if(timeframeSeconds < 3600)
   {
      lowerThreshold = timeframeSeconds * 3;
      upperThreshold = (long)(3600 * 1.5);
   }
   else
   {
      lowerThreshold = timeframeSeconds * 3;
      upperThreshold = (long)(86400 * 1.5);
   }

   int handle = FileOpen(filename, FileReadFlags(), '\n');
   if(handle == INVALID_HANDLE)
   {
      Print("[", timeframeLabel, "] Post-process error while opening file. Error: ",
            GetLastError());
      return -1;
   }

   int columnCount = SelectedColumnCount();

   if(!FileIsEnding(handle))
      FileReadString(handle);

   string timestamps[];
   string rows[];
   int rowCount = 0;

   while(!FileIsEnding(handle))
   {
      string rowText = SanitizeCsvLine(FileReadString(handle));
      if(rowText == "")
         continue;

      string values[];
      if(StringSplit(rowText, ',', values) < columnCount)
         continue;

      ArrayResize(timestamps, rowCount + 1);
      ArrayResize(rows, rowCount + 1);
      timestamps[rowCount] = values[0];
      rows[rowCount] = rowText;
      rowCount++;
   }
   FileClose(handle);

   if(rowCount < 10)
      return 0;

   int cutIndex = 0;

   for(int row = rowCount - 2; row >= 5; row--)
   {
      datetime t1 = StringToTime(timestamps[row]);
      datetime t2 = StringToTime(timestamps[row + 1]);
      if(t1 == 0 || t2 == 0)
         continue;

      long diff = (long)(t2 - t1);
      if(diff > lowerThreshold && diff < upperThreshold)
      {
         int suspiciousRows = 0;
         for(int previous = MathMax(0, row - 5); previous < row; previous++)
         {
            datetime ta = StringToTime(timestamps[previous]);
            datetime tb = StringToTime(timestamps[previous + 1]);
            if(ta == 0 || tb == 0)
               continue;

            long previousDiff = (long)(tb - ta);
            if(previousDiff > lowerThreshold && previousDiff < upperThreshold)
               suspiciousRows++;
         }

         if(suspiciousRows >= 2)
         {
            cutIndex = row + 1;
            break;
         }
      }
   }

   if(cutIndex == 0)
      return 0;

   handle = FileOpen(filename, FileOpenFlags(), '\n');
   if(handle == INVALID_HANDLE)
   {
      Print("[", timeframeLabel, "] Post-process error while rewriting file. Error: ",
            GetLastError());
      return -1;
   }

   WriteCsvHeader(handle);

   int writtenRows = 0;
   for(int row = cutIndex; row < rowCount; row++)
   {
      FileWriteString(handle, rows[row] + "\r\n");
      writtenRows++;
   }
   FileClose(handle);

   Print("[", timeframeLabel, "] Post-process removed ", cutIndex,
         " mixed-history row(s). Final rows: ", writtenRows,
         ". First valid row: ", timestamps[cutIndex]);

   return cutIndex;
}

//+------------------------------------------------------------------+
//| Export one timeframe                                             |
//+------------------------------------------------------------------+
bool ExportTimeframe(const string symbol,
                     const ENUM_TIMEFRAMES timeframe)
{
   string label = TimeframeName(timeframe);
   string filename = symbol + "_" + label + ".csv";
   uint startTick = GetTickCount();

   ShowProgress("Preparing " + label + " export...", "Requesting available broker history.");

   MqlRates preloadRates[];
   ArraySetAsSeries(preloadRates, true);
   ResetLastError();
   int preloadCount = CopyRates(symbol, timeframe, 0, 1000, preloadRates);
   if(preloadCount <= 0)
      Print("[", label, "] Initial history request returned ", preloadCount,
            ". Error: ", GetLastError());

   Sleep(300);

   int totalBars = iBars(symbol, timeframe);
   if(totalBars <= 0)
   {
      string message = "[" + label + "] No history available. Open the chart, press Ctrl+Home, wait for the history to load, and run the script again.";
      Print(message);
      Alert(message);
      return false;
   }

   datetime firstAvailable = 0;
   SeriesInfoInteger(symbol, timeframe, SERIES_FIRSTDATE, firstAvailable);

   int fromShift = iBarShift(symbol, timeframe, g_effectiveEndDate, false);
   int toShift = iBarShift(symbol, timeframe, InpStartDate, false);
   if(fromShift < 0)
      fromShift = 0;
   if(toShift >= totalBars)
      toShift = totalBars - 1;

   int estimatedRows = MathMax(toShift - fromShift + 1, 1);
   Print("[", label, "] Available bars: ", totalBars,
         ". Estimated export rows: ", estimatedRows);

    MqlRates rates[];
   ArraySetAsSeries(rates, true);
   ResetLastError();
   int copiedRates = CopyRates(symbol, timeframe, 0, totalBars, rates);
   if(copiedRates <= 0)
   {
      string message = "[" + label + "] Cannot load rates for export. Error: " +
                       IntegerToString(GetLastError());
      Print(message);
      Alert(message);
      return false;
   }

   int handle = FileOpen(filename, FileOpenFlags(), '\n');
   if(handle == INVALID_HANDLE)
   {
      string message = "[" + label + "] Cannot create file. Error: " +
                       IntegerToString(GetLastError());
      Print(message);
      Alert(message);
      return false;
   }

   WriteCsvHeader(handle);

   int exportedRows = 0;
   int lastPrintedPercent = -1;
   int progressStep = MathMax(1, MathMin(InpProgressStepPercent, 50));

   for(int bar = copiedRates - 1; bar >= 0; bar--)
   {
      datetime t = rates[bar].time;
      if(t < InpStartDate || t > g_effectiveEndDate)
         continue;

      double o = rates[bar].open;
      double h = rates[bar].high;
      double l = rates[bar].low;
      double c = rates[bar].close;
      long v = (long)rates[bar].tick_volume;
      int spread = (int)rates[bar].spread;

      if(o <= 0 || h <= 0 || l <= 0 || c <= 0)
         continue;
      if(h < l)
         continue;

      WriteCsvRow(handle, t, o, h, l, c, v, spread);
      exportedRows++;

      int percent = (int)MathFloor((double)exportedRows / estimatedRows * 100);
      if(percent >= lastPrintedPercent + progressStep && percent <= 100)
      {
         lastPrintedPercent = percent - (percent % progressStep);
         Print("[", label, "] ", lastPrintedPercent, "% - ", exportedRows, " rows");
         ShowProgress("Exporting " + label + "...",
                      IntegerToString(lastPrintedPercent) + "% - " +
                      IntegerToString(exportedRows) + " row(s)");
      }
   }
   FileClose(handle);

   if(exportedRows == 0)
   {
      string message = "[" + label + "] No rows exported for the selected date range. First available history: " +
                       TimeToString(firstAvailable);
      Print(message);
      Alert(message);
      FileDelete(filename, (InpUseCommonFilesFolder ? FILE_COMMON : 0));
      return false;
   }

   long timeframeSeconds = PeriodSeconds(timeframe);
   int removedRows = FilterMixedHistoryRows(filename, timeframeSeconds, label);
   int finalRows = exportedRows - MathMax(removedRows, 0);
   int elapsedSeconds = (int)((GetTickCount() - startTick) / 1000);

   ShowProgress("Finished " + label + " export.",
                IntegerToString(finalRows) + " row(s) written in " +
                IntegerToString(elapsedSeconds) + "s.");

   Print("[OK] ", filename, " - ", finalRows, " row(s)",
         (removedRows > 0 ? " (" + IntegerToString(removedRows) + " removed)" : ""),
         " - ", elapsedSeconds, "s");

   return true;
}

bool ValidateInputs()
{
   g_effectiveEndDate = ResolveEndDate();

   if(InpStartDate > g_effectiveEndDate)
   {
      Alert("Candle History Exporter: Start date must be earlier than end date.");
      return false;
   }

   if(!InpExportM1 && !InpExportM2 && !InpExportM3 && !InpExportM4 &&
      !InpExportM5 && !InpExportM6 && !InpExportM10 && !InpExportM12 &&
      !InpExportM15 && !InpExportM20 && !InpExportM30 &&
      !InpExportH1 && !InpExportH2 && !InpExportH3 && !InpExportH4 &&
      !InpExportH6 && !InpExportH8 && !InpExportH12 &&
      !InpExportD1 && !InpExportW1 && !InpExportMN1)
   {
      Alert("Candle History Exporter: select at least one timeframe.");
      return false;
   }

   if(SelectedColumnCount() == 0)
   {
      Alert("Candle History Exporter: select at least one output column.");
      return false;
   }

   return true;
}

void TryExport(const bool enabled,
               const string symbol,
               const ENUM_TIMEFRAMES timeframe,
               int &successCount,
               int &errorCount)
{
   if(!enabled)
      return;

   if(ExportTimeframe(symbol, timeframe))
      successCount++;
   else
      errorCount++;
}

//+------------------------------------------------------------------+
//| OnStart                                                          |
//+------------------------------------------------------------------+
void OnStart()
{
   if(!ValidateInputs())
      return;

   string symbol = _Symbol;
   uint totalStartTick = GetTickCount();
   int successCount = 0;
   int errorCount = 0;

   Print("==============================================");
   Print("Candle History Exporter");
   Print("Symbol: ", symbol);
   Print("Start: ", TimeToString(InpStartDate));
   Print("End:   ", TimeToString(g_effectiveEndDate));
   Print("Output folder: ", OutputFolderText());
   Print("Tip: for deeper history, open the symbol on D1, press Ctrl+Home, wait for broker history to load, then run the script.");
   Print("==============================================");

   ShowProgress("Starting export...", "Selected symbol: " + symbol);

   TryExport(InpExportM1,  symbol, PERIOD_M1,  successCount, errorCount);
   TryExport(InpExportM2,  symbol, PERIOD_M2,  successCount, errorCount);
   TryExport(InpExportM3,  symbol, PERIOD_M3,  successCount, errorCount);
   TryExport(InpExportM4,  symbol, PERIOD_M4,  successCount, errorCount);
   TryExport(InpExportM5,  symbol, PERIOD_M5,  successCount, errorCount);
   TryExport(InpExportM6,  symbol, PERIOD_M6,  successCount, errorCount);
   TryExport(InpExportM10, symbol, PERIOD_M10, successCount, errorCount);
   TryExport(InpExportM12, symbol, PERIOD_M12, successCount, errorCount);
   TryExport(InpExportM15, symbol, PERIOD_M15, successCount, errorCount);
   TryExport(InpExportM20, symbol, PERIOD_M20, successCount, errorCount);
   TryExport(InpExportM30, symbol, PERIOD_M30, successCount, errorCount);

   TryExport(InpExportH1,  symbol, PERIOD_H1,  successCount, errorCount);
   TryExport(InpExportH2,  symbol, PERIOD_H2,  successCount, errorCount);
   TryExport(InpExportH3,  symbol, PERIOD_H3,  successCount, errorCount);
   TryExport(InpExportH4,  symbol, PERIOD_H4,  successCount, errorCount);
   TryExport(InpExportH6,  symbol, PERIOD_H6,  successCount, errorCount);
   TryExport(InpExportH8,  symbol, PERIOD_H8,  successCount, errorCount);
   TryExport(InpExportH12, symbol, PERIOD_H12, successCount, errorCount);

   TryExport(InpExportD1,  symbol, PERIOD_D1,  successCount, errorCount);
   TryExport(InpExportW1,  symbol, PERIOD_W1,  successCount, errorCount);
   TryExport(InpExportMN1, symbol, PERIOD_MN1, successCount, errorCount);

   int minutes = (int)((GetTickCount() - totalStartTick) / 60000);
   int seconds = (int)(((GetTickCount() - totalStartTick) % 60000) / 1000);

   Print("==============================================");
   Print("Completed. Success: ", successCount, " | Errors: ", errorCount);
   Print("Elapsed time: ", minutes, "m ", seconds, "s");
   Print("Files saved in: ", OutputFolderText());
   Print("==============================================");

   ShowProgress("Completed.",
                "Success: " + IntegerToString(successCount) +
                " | Errors: " + IntegerToString(errorCount));

   string finalMessage;
   if(successCount > 0 && errorCount == 0)
      finalMessage = IntegerToString(successCount) + " file(s) exported successfully.\n\nFiles saved in:\n" +
                     OutputFolderText() +
                     "\n\nIf the exported history is too short, open the symbol on D1, press Ctrl+Home to load more broker history, then run the script again.";
   else if(successCount > 0)
      finalMessage = IntegerToString(successCount) + " file(s) exported. " +
                     IntegerToString(errorCount) + " timeframe(s) failed.\n\nCheck the Experts log for details.\n\nFiles saved in:\n" +
                     OutputFolderText();
   else
      finalMessage = "No files were exported.\n\nCheck the Experts log and make sure the selected symbol has history loaded.";

   MessageBox(finalMessage, "Candle History Exporter", MB_OK);
   Comment("");
}
//+------------------------------------------------------------------+

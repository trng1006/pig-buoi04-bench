-- BT11 & BT12 (1987-1996)
SET default_parallel 4;
dataset_raw = LOAD '/dataexpo/{1987,1988,1989,1990,1991,1992,1993,1994,1995,1996}.csv'
  USING PigStorage(',') AS (
    Year:chararray, Month:chararray, DayofMonth:chararray, DayOfWeek:chararray,
    DepTime:chararray, CRSDepTime:chararray, ArrTime:chararray, CRSArrTime:chararray,
    UniqueCarrier:chararray, FlightNum:chararray, TailNum:chararray,
    ActualElapsedTime:chararray, CRSElapsedTime:chararray, AirTime:chararray,
    ArrDelay:int, DepDelay:int, Origin:chararray, Dest:chararray,
    Distance:chararray, TaxiIn:chararray, TaxiOut:chararray,
    Cancelled:chararray, CancellationCode:chararray
  );
dataset = FILTER dataset_raw BY Year != 'Year';

bt11_g = GROUP dataset BY UniqueCarrier;
bt11_r = FOREACH bt11_g {
  canc = FILTER dataset BY Cancelled == '1';
  GENERATE group AS Carrier, COUNT_STAR(dataset) AS TotalFlights, COUNT_STAR(canc) AS CancelledFlights;
};
bt11_f = FILTER bt11_r BY TotalFlights >= 10000;
bt11_p = FOREACH bt11_f GENERATE Carrier, TotalFlights, CancelledFlights,
  ROUND_TO(100.0 * CancelledFlights / TotalFlights, 2) AS CancelPct;
bt11_s = ORDER bt11_p BY CancelPct DESC;
rmf /user/hadoopuser/bt11_cancel_rate_carrier;
STORE bt11_s INTO '/user/hadoopuser/bt11_cancel_rate_carrier' USING PigStorage(',');

bt12_r = FOREACH dataset GENERATE Year,
  (Cancelled == '1' ? 1 : 0) AS IsCanc,
  ((CancellationCode IS NOT NULL AND CancellationCode != '' AND CancellationCode != 'NA') ? 1 : 0) AS HasCode;
bt12_g = GROUP bt12_r BY Year;
bt12_c = FOREACH bt12_g GENERATE group AS Year, COUNT_STAR(bt12_r) AS TotalFlights,
  SUM(bt12_r.IsCanc) AS CancelledFlights, SUM(bt12_r.HasCode) AS HasCancelCode;
bt12_s = ORDER bt12_c BY Year ASC;
rmf /user/hadoopuser/bt12_check_87_96;
STORE bt12_s INTO '/user/hadoopuser/bt12_check_87_96' USING PigStorage(',');

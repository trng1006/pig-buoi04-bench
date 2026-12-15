-- BT16 & BT17
SET default_parallel 4;
dataset_raw = LOAD '/dataexpo/{1987,1988,1989,1990,1991,1992,1993,1994,1995,1996}.csv'
  USING PigStorage(',') AS (
    Year:chararray, Month:chararray, DayofMonth:chararray, DayOfWeek:chararray,
    DepTime:chararray, CRSDepTime:chararray, ArrTime:chararray, CRSArrTime:chararray,
    UniqueCarrier:chararray, FlightNum:chararray, TailNum:chararray,
    ActualElapsedTime:chararray, CRSElapsedTime:chararray, AirTime:chararray,
    ArrDelay:int, DepDelay:int, Origin:chararray, Dest:chararray,
    Distance:chararray, TaxiIn:chararray, TaxiOut:chararray, Cancelled:chararray
  );
dataset = FILTER dataset_raw BY Year != 'Year';

bt16_f = FILTER dataset BY ArrDelay IS NOT NULL AND ArrDelay > 0;
bt16_g = GROUP bt16_f BY Year;
bt16_t = FOREACH bt16_g GENERATE group AS Year, SUM(bt16_f.ArrDelay) AS TotalArrDelayMin, COUNT_STAR(bt16_f) AS NLateFlights;
bt16_s = ORDER bt16_t BY Year ASC;
rmf /user/hadoopuser/bt16_year_delay;
STORE bt16_s INTO '/user/hadoopuser/bt16_year_delay' USING PigStorage(',');

bt17_r = FOREACH dataset GENERATE (int)Month AS Month, (Cancelled == '1' ? 1 : 0) AS IsCanc;
bt17_g = GROUP bt17_r BY Month;
bt17_t = FOREACH bt17_g GENERATE group AS Month, COUNT_STAR(bt17_r) AS TotalFlights,
  SUM(bt17_r.IsCanc) AS CancelledFlights,
  ROUND_TO(100.0 * SUM(bt17_r.IsCanc) / COUNT_STAR(bt17_r), 2) AS CancelPct;
bt17_s = ORDER bt17_t BY Month ASC;
rmf /user/hadoopuser/bt17_month_cancel_rate;
STORE bt17_s INTO '/user/hadoopuser/bt17_month_cancel_rate' USING PigStorage(',');

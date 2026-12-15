-- Part 2B: Multi-Query Pig batch cho BT16, BT17, BT18, BT19
SET default_parallel 4;

dataset_raw = LOAD '/dataexpo/{1987,1988,1989,1990,1991,1992,1993,1994,1995,1996}.csv'
  USING PigStorage(',') AS (
    Year:chararray, Month:chararray, DayofMonth:chararray, DayOfWeek:chararray,
    DepTime:chararray, CRSDepTime:chararray, ArrTime:chararray, CRSArrTime:chararray,
    UniqueCarrier:chararray, FlightNum:chararray, TailNum:chararray,
    ActualElapsedTime:chararray, CRSElapsedTime:chararray, AirTime:chararray,
    ArrDelay:int, DepDelay:int, Origin:chararray, Dest:chararray,
    Distance:chararray, TaxiIn:chararray, TaxiOut:chararray,
    Cancelled:chararray, CancellationCode:chararray, Diverted:chararray,
    CarrierDelay:chararray, WeatherDelay:int, NASDelay:chararray,
    SecurityDelay:chararray, LateAircraftDelay:chararray
  );
dataset = FILTER dataset_raw BY Year != 'Year';

-- BT16: Tong ArrDelay duong theo nam (1987-1996)
bt16_f = FILTER dataset BY ArrDelay IS NOT NULL AND ArrDelay > 0;
bt16_g = GROUP bt16_f BY Year;
bt16_t = FOREACH bt16_g GENERATE group AS Year, SUM(bt16_f.ArrDelay) AS TotalArrDelayMin, COUNT_STAR(bt16_f) AS NLateFlights;
bt16_s = ORDER bt16_t BY Year ASC;
rmf /user/hadoopuser/bt16_year_delay;
STORE bt16_s INTO '/user/hadoopuser/bt16_year_delay' USING PigStorage(',');

-- BT17: Thang co ty le huy chuyen cao nhat (12 thang)
bt17_r = FOREACH dataset GENERATE (int)Month AS Month, (Cancelled == '1' ? 1 : 0) AS IsCanc;
bt17_g = GROUP bt17_r BY Month;
bt17_t = FOREACH bt17_g GENERATE group AS Month, COUNT_STAR(bt17_r) AS TotalFlights,
  SUM(bt17_r.IsCanc) AS CancelledFlights,
  ROUND_TO(100.0 * SUM(bt17_r.IsCanc) / COUNT_STAR(bt17_r), 2) AS CancelPct;
bt17_s = ORDER bt17_t BY Month ASC;
rmf /user/hadoopuser/bt17_month_cancel_rate;
STORE bt17_s INTO '/user/hadoopuser/bt17_month_cancel_rate' USING PigStorage(',');

-- BT18: 10 san bay den (Dest) dong nhat
bt18_f = FILTER dataset BY Dest IS NOT NULL AND Dest != '';
bt18_g = GROUP bt18_f BY Dest;
bt18_c = FOREACH bt18_g GENERATE group AS Dest, COUNT_STAR(bt18_f) AS NArrivals;
bt18_s = ORDER bt18_c BY NArrivals DESC;
bt18_top10 = LIMIT bt18_s 10;
rmf /user/hadoopuser/bt18_top10_dest;
STORE bt18_top10 INTO '/user/hadoopuser/bt18_top10_dest' USING PigStorage(',');

-- BT19: Do tre khoi hanh TB (DepDelay) theo gio khoi hanh du kien (0-23)
bt19_f = FILTER dataset BY DepDelay IS NOT NULL AND CRSDepTime IS NOT NULL AND CRSDepTime MATCHES '[0-9]{1,4}';
bt19_h = FOREACH bt19_f GENERATE (((int)CRSDepTime / 100) == 24 ? 0 : ((int)CRSDepTime / 100)) AS Hour, DepDelay;
bt19_v = FILTER bt19_h BY Hour >= 0 AND Hour <= 23;
bt19_g = GROUP bt19_v BY Hour;
bt19_a = FOREACH bt19_g GENERATE group AS Hour, ROUND_TO(AVG(bt19_v.DepDelay), 2) AS AvgDepDelay, COUNT_STAR(bt19_v) AS NFlights;
bt19_s = ORDER bt19_a BY Hour ASC;
rmf /user/hadoopuser/bt19_hour_dep_delay;
STORE bt19_s INTO '/user/hadoopuser/bt19_hour_dep_delay' USING PigStorage(',');

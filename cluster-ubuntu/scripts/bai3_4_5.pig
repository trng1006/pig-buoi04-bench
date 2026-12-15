-- Bai 3, Bai 4 & Bai 5 (1987-1996)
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
valid = FILTER dataset BY (ArrDelay IS NOT NULL) AND (DepDelay IS NOT NULL);

b3_raw = FOREACH valid GENERATE UniqueCarrier AS Carrier, ArrDelay;
b3_grp = GROUP b3_raw BY Carrier;
b3_avg = FOREACH b3_grp GENERATE group AS Carrier,
  ROUND_TO(AVG(b3_raw.ArrDelay), 2) AS AvgArr, COUNT_STAR(b3_raw) AS NFlights;
b3_sorted = ORDER b3_avg BY AvgArr ASC;
b3_best5 = LIMIT b3_sorted 5;
rmf /user/hadoopuser/bai3_best5_carrier;
STORE b3_best5 INTO '/user/hadoopuser/bai3_best5_carrier' USING PigStorage(',');

b4_late = FILTER dataset BY ArrDelay IS NOT NULL AND ArrDelay > 0 AND Origin IS NOT NULL AND Origin != '';
b4_grp = GROUP b4_late BY Origin;
b4_tot = FOREACH b4_grp GENERATE group AS Origin, SUM(b4_late.ArrDelay) AS TotArrDelay, COUNT_STAR(b4_late) AS NLate;
b4_sorted = ORDER b4_tot BY TotArrDelay DESC;
b4_top10 = LIMIT b4_sorted 10;
rmf /user/hadoopuser/bai4_top10_origin;
STORE b4_top10 INTO '/user/hadoopuser/bai4_top10_origin' USING PigStorage(',');

b5_fl = FILTER dataset BY Cancelled != '1';
b5_raw = FOREACH b5_fl GENERATE (int)Month AS M,
  (((ArrDelay IS NOT NULL AND ArrDelay > 0) OR (DepDelay IS NOT NULL AND DepDelay > 0)) ? 1 : 0) AS IsDelay;
b5_grp = GROUP b5_raw BY M;
b5_rate = FOREACH b5_grp GENERATE group AS Month, COUNT_STAR(b5_raw) AS NFlights,
  ROUND_TO(100.0 * SUM(b5_raw.IsDelay) / COUNT_STAR(b5_raw), 2) AS DelayPct;
b5_sorted = ORDER b5_rate BY Month ASC;
rmf /user/hadoopuser/bai5_month_delay_rate;
STORE b5_sorted INTO '/user/hadoopuser/bai5_month_delay_rate' USING PigStorage(',');

-- BT06, BT07, BT08, BT09
SET default_parallel 4;
dataset_raw = LOAD '/dataexpo/{1987,1988,1989,1990,1991,1992,1993,1994,1995,1996}.csv'
  USING PigStorage(',') AS (
    Year:chararray, Month:chararray, DayofMonth:chararray, DayOfWeek:chararray,
    DepTime:chararray, CRSDepTime:chararray, ArrTime:chararray, CRSArrTime:chararray,
    UniqueCarrier:chararray, FlightNum:chararray, TailNum:chararray,
    ActualElapsedTime:chararray, CRSElapsedTime:chararray, AirTime:chararray,
    ArrDelay:int, DepDelay:int, Origin:chararray, Dest:chararray,
    Distance:chararray, TaxiIn:chararray, TaxiOut:chararray,
    Cancelled:chararray, CancellationCode:chararray, Diverted:chararray
  );
dataset = FILTER dataset_raw BY Year != 'Year';

bt06_f = FILTER dataset BY ArrDelay IS NOT NULL;
bt06_r = FOREACH bt06_f GENERATE (int)DayOfWeek AS DayOfWeek, ArrDelay;
bt06_g = GROUP bt06_r BY DayOfWeek;
bt06_a = FOREACH bt06_g GENERATE group AS DayOfWeek, ROUND_TO(AVG(bt06_r.ArrDelay), 2) AS AvgArrDelay, COUNT_STAR(bt06_r) AS NFlights;
bt06_s = ORDER bt06_a BY DayOfWeek ASC;
rmf /user/hadoopuser/bt06_dow_delay;
STORE bt06_s INTO '/user/hadoopuser/bt06_dow_delay' USING PigStorage(',');

bt07_r = FOREACH dataset GENERATE UniqueCarrier AS Carrier, (int)Distance AS Dist;
bt07_f = FILTER bt07_r BY Dist IS NOT NULL AND Dist > 0;
bt07_g = GROUP bt07_f BY Carrier;
bt07_t = FOREACH bt07_g GENERATE group AS Carrier, SUM(bt07_f.Dist) AS TotalDist, COUNT_STAR(bt07_f) AS NFlights;
bt07_s = ORDER bt07_t BY TotalDist DESC;
bt07_top5 = LIMIT bt07_s 5;
rmf /user/hadoopuser/bt07_top5_distance;
STORE bt07_top5 INTO '/user/hadoopuser/bt07_top5_distance' USING PigStorage(',');

bt08_f = FILTER dataset BY Diverted == '1';
bt08_g = GROUP bt08_f BY Year;
bt08_c = FOREACH bt08_g GENERATE group AS Year, COUNT_STAR(bt08_f) AS NDiverted;
bt08_s = ORDER bt08_c BY Year ASC;
rmf /user/hadoopuser/bt08_diverted_year;
STORE bt08_s INTO '/user/hadoopuser/bt08_diverted_year' USING PigStorage(',');

bt09_p = FOREACH bt06_f GENERATE Year, Month, DayofMonth, UniqueCarrier, Origin, Dest, ArrDelay;
bt09_s = ORDER bt09_p BY ArrDelay DESC;
bt09_top5 = LIMIT bt09_s 5;
rmf /user/hadoopuser/bt09_top5_late_flights;
STORE bt09_top5 INTO '/user/hadoopuser/bt09_top5_late_flights' USING PigStorage(',');

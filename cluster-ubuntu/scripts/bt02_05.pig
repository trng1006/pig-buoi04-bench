-- BT02, BT03, BT04, BT05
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

bt02_g = GROUP dataset BY Year;
bt02_c = FOREACH bt02_g GENERATE group AS Year, COUNT_STAR(dataset) AS NFlights;
bt02_s = ORDER bt02_c BY Year ASC;
rmf /user/hadoopuser/q_year_count;
STORE bt02_s INTO '/user/hadoopuser/q_year_count' USING PigStorage(',');

bt03_f = FILTER dataset BY Cancelled == '1';
bt03_m = FOREACH bt03_f GENERATE (int)Month AS Month;
bt03_g = GROUP bt03_m BY Month;
bt03_c = FOREACH bt03_g GENERATE group AS Month, COUNT_STAR(bt03_m) AS NCancelled;
bt03_s = ORDER bt03_c BY Month ASC;
rmf /user/hadoopuser/bt03_cancel_month;
STORE bt03_s INTO '/user/hadoopuser/bt03_cancel_month' USING PigStorage(',');

bt04_g = GROUP dataset BY UniqueCarrier;
bt04_c = FOREACH bt04_g GENERATE group AS Carrier, COUNT_STAR(dataset) AS NFlights;
bt04_s = ORDER bt04_c BY NFlights DESC;
bt04_top10 = LIMIT bt04_s 10;
rmf /user/hadoopuser/bt04_top10_carrier;
STORE bt04_top10 INTO '/user/hadoopuser/bt04_top10_carrier' USING PigStorage(',');

bt05_g = GROUP dataset BY (Origin, Dest);
bt05_c = FOREACH bt05_g GENERATE FLATTEN(group) AS (Origin, Dest), COUNT_STAR(dataset) AS NFlights;
bt05_s = ORDER bt05_c BY NFlights DESC;
bt05_top10 = LIMIT bt05_s 10;
rmf /user/hadoopuser/bt05_top10_route;
STORE bt05_top10 INTO '/user/hadoopuser/bt05_top10_route' USING PigStorage(',');

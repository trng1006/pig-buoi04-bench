-- BT21 & BT22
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

bt21_g1 = GROUP valid BY (UniqueCarrier, Origin);
bt21_avg = FOREACH bt21_g1 GENERATE FLATTEN(group) AS (Carrier, Origin),
  ROUND_TO(AVG(valid.ArrDelay), 2) AS AvgArr, COUNT_STAR(valid) AS NFlights;
bt21_g2 = GROUP bt21_avg BY Carrier;
bt21_worst = FOREACH bt21_g2 {
  ord = ORDER bt21_avg BY AvgArr DESC;
  top1 = LIMIT ord 1;
  GENERATE FLATTEN(top1);
};
bt21_s = ORDER bt21_worst BY AvgArr DESC;
rmf /user/hadoopuser/bt21_worst_origin;
STORE bt21_s INTO '/user/hadoopuser/bt21_worst_origin' USING PigStorage(',');

bt22_r = FOREACH dataset GENERATE Year,
  ((Cancelled != '1' AND ArrDelay IS NOT NULL) ? 1 : 0) AS IsValid,
  ((Cancelled != '1' AND ArrDelay IS NOT NULL AND ArrDelay > 15) ? 1 : 0) AS IsLate15;
bt22_g = GROUP bt22_r BY Year;
bt22_c = FOREACH bt22_g GENERATE group AS Year, COUNT_STAR(bt22_r) AS TotalAll,
  SUM(bt22_r.IsValid) AS ValidFlights, SUM(bt22_r.IsLate15) AS NLate15,
  ROUND_TO(100.0 * SUM(bt22_r.IsLate15) / SUM(bt22_r.IsValid), 2) AS PctLate15_Valid,
  ROUND_TO(100.0 * SUM(bt22_r.IsLate15) / COUNT_STAR(bt22_r), 2) AS PctLate15_All;
bt22_s = ORDER bt22_c BY Year ASC;
rmf /user/hadoopuser/bt22_trend_late15;
STORE bt22_s INTO '/user/hadoopuser/bt22_trend_late15' USING PigStorage(',');

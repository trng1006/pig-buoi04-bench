-- BT23 & BT24
SET default_parallel 4;
dataset_raw = LOAD '/dataexpo/{1987,1988,1989,1990,1991,1992,1993,1994,1995,1996}.csv'
  USING PigStorage(',') AS (
    Year:chararray, Month:chararray, DayofMonth:chararray, DayOfWeek:chararray,
    DepTime:chararray, CRSDepTime:chararray, ArrTime:chararray, CRSArrTime:chararray,
    UniqueCarrier:chararray, FlightNum:chararray, TailNum:chararray,
    ActualElapsedTime:chararray, CRSElapsedTime:chararray, AirTime:chararray,
    ArrDelay:int, DepDelay:int
  );
dataset = FILTER dataset_raw BY Year != 'Year';

bt23_r = FOREACH dataset GENERATE Year,
  (ArrDelay IS NULL ? 1 : 0) AS MissArr,
  (DepDelay IS NULL ? 1 : 0) AS MissDep,
  ((ArrDelay IS NULL OR DepDelay IS NULL) ? 1 : 0) AS MissAny;
bt23_g = GROUP bt23_r BY Year;
bt23_c = FOREACH bt23_g GENERATE group AS Year, COUNT_STAR(bt23_r) AS TotalRows,
  SUM(bt23_r.MissArr) AS MissArrCnt, SUM(bt23_r.MissDep) AS MissDepCnt,
  SUM(bt23_r.MissAny) AS MissAnyCnt,
  ROUND_TO(100.0 * SUM(bt23_r.MissAny) / COUNT_STAR(bt23_r), 2) AS PctMissAny;
bt23_s = ORDER bt23_c BY Year ASC;
rmf /user/hadoopuser/bt23_na_yearly;
STORE bt23_s INTO '/user/hadoopuser/bt23_na_yearly' USING PigStorage(',');

bt23_cmp = FOREACH dataset GENERATE UniqueCarrier AS Carrier,
  ArrDelay AS ArrDrop,
  (ArrDelay IS NULL ? 0 : ArrDelay) AS ArrZero;
bt23_cg = GROUP bt23_cmp BY Carrier;
bt23_cc = FOREACH bt23_cg GENERATE group AS Carrier,
  COUNT_STAR(bt23_cmp) AS TotalAll, COUNT(bt23_cmp.ArrDrop) AS ValidCnt,
  ROUND_TO(AVG(bt23_cmp.ArrDrop), 2) AS AvgDropNull,
  ROUND_TO(AVG(bt23_cmp.ArrZero), 2) AS AvgFillZero;
bt23_cs = ORDER bt23_cc BY AvgDropNull ASC;
rmf /user/hadoopuser/bt23_drop_vs_zero;
STORE bt23_cs INTO '/user/hadoopuser/bt23_drop_vs_zero' USING PigStorage(',');

bt24_f = FILTER dataset BY Year IS NOT NULL AND Month IS NOT NULL AND DayofMonth IS NOT NULL;
bt24_d = FOREACH bt24_f GENERATE
  CONCAT(
    CONCAT(CONCAT(Year, '-'), (SIZE(Month) == 1 ? CONCAT('0', Month) : Month)),
    CONCAT('-', (SIZE(DayofMonth) == 1 ? CONCAT('0', DayofMonth) : DayofMonth))
  ) AS FlightDate;
bt24_g = GROUP bt24_d BY FlightDate;
bt24_c = FOREACH bt24_g GENERATE group AS FlightDate, COUNT_STAR(bt24_d) AS NFlights;
bt24_desc = ORDER bt24_c BY NFlights DESC;
bt24_asc = ORDER bt24_c BY NFlights ASC;
bt24_top10 = LIMIT bt24_desc 10;
bt24_bot10 = LIMIT bt24_asc 10;
rmf /user/hadoopuser/bt24_top10_days;
rmf /user/hadoopuser/bt24_bot10_days;
STORE bt24_top10 INTO '/user/hadoopuser/bt24_top10_days' USING PigStorage(',');
STORE bt24_bot10 INTO '/user/hadoopuser/bt24_bot10_days' USING PigStorage(',');

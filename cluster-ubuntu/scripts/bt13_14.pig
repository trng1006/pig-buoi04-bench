-- BT13 (JOIN & COGROUP carriers.csv) & BT14 (Level)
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
valid = FILTER dataset BY (ArrDelay IS NOT NULL) AND (DepDelay IS NOT NULL);

carriers_raw = LOAD '/dataexpo/carriers.csv' USING PigStorage(',') AS (Code:chararray, Description:chararray);
carriers = FILTER carriers_raw BY Code != 'Code';

b3_raw = FOREACH valid GENERATE UniqueCarrier AS Carrier, ArrDelay;
b3_grp = GROUP b3_raw BY Carrier;
b3_avg = FOREACH b3_grp GENERATE group AS Carrier, ROUND_TO(AVG(b3_raw.ArrDelay), 2) AS AvgArr, COUNT_STAR(b3_raw) AS NFlights;
b3_sorted = ORDER b3_avg BY AvgArr ASC;
b3_best5 = LIMIT b3_sorted 5;

bt13_j = JOIN b3_best5 BY Carrier, carriers BY Code;
bt13_out = FOREACH bt13_j GENERATE b3_best5::Carrier AS Code, carriers::Description AS CarrierName,
  b3_best5::AvgArr AS AvgArr, b3_best5::NFlights AS NFlights;
bt13_s = ORDER bt13_out BY AvgArr ASC;
rmf /user/hadoopuser/bt13_join_carriers;
STORE bt13_s INTO '/user/hadoopuser/bt13_join_carriers' USING PigStorage(',');

bt13_cg = COGROUP b3_best5 BY Carrier INNER, carriers BY Code INNER;
rmf /user/hadoopuser/bt13_cogroup_demo;
STORE bt13_cg INTO '/user/hadoopuser/bt13_cogroup_demo' USING PigStorage('|');

bt14_f = FILTER dataset BY ArrDelay IS NOT NULL;
bt14_lv = FOREACH bt14_f GENERATE UniqueCarrier AS Carrier,
  (ArrDelay <= 0 ? 1 : 0) AS IsDungGio,
  ((ArrDelay > 0 AND ArrDelay <= 15) ? 1 : 0) AS IsTreNhe,
  (ArrDelay > 15 ? 1 : 0) AS IsTreNang;
bt14_g = GROUP bt14_lv BY Carrier;
bt14_c = FOREACH bt14_g GENERATE group AS Carrier, COUNT_STAR(bt14_lv) AS TotalValid,
  SUM(bt14_lv.IsDungGio) AS DungGio, SUM(bt14_lv.IsTreNhe) AS TreNhe, SUM(bt14_lv.IsTreNang) AS TreNang,
  ROUND_TO(100.0 * SUM(bt14_lv.IsDungGio) / COUNT_STAR(bt14_lv), 2) AS PctDungGio,
  ROUND_TO(100.0 * SUM(bt14_lv.IsTreNhe) / COUNT_STAR(bt14_lv), 2) AS PctTreNhe,
  ROUND_TO(100.0 * SUM(bt14_lv.IsTreNang) / COUNT_STAR(bt14_lv), 2) AS PctTreNang;
bt14_s = ORDER bt14_c BY TotalValid DESC;
rmf /user/hadoopuser/bt14_level_carrier;
STORE bt14_s INTO '/user/hadoopuser/bt14_level_carrier' USING PigStorage(',');

-- Part 3: Multi-Query Pig batch cho BT21, BT22, BT23, BT24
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
valid = FILTER dataset BY (ArrDelay IS NOT NULL) AND (DepDelay IS NOT NULL);

-- BT21: San bay xuat phat (Origin) co ArrDelay TB cao nhat cua moi hang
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

-- BT22: Xu huong ty le chuyen tre > 15 phut theo nam (1987-1996)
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

-- BT23 (Phan 1): Ty le ban ghi thieu ArrDelay hoac DepDelay theo nam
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

-- BT23 (Phan 2): So sanh AVG(ArrDelay) theo hang: Loai bo null vs Thay null = 0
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

-- BT24: Thong ke theo ngay yyyy-mm-dd (Top 10 nhieu nhat & Top 10 it nhat)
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

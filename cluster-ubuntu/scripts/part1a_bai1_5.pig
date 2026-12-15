-- Part 1A: Multi-Query Pig batch cho Thuc hanh Bai 1-5 (1987-1996)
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

-- Bai 1: Tong thoi gian tre duong theo thang (dung dataset)
b1_rec = FOREACH dataset GENERATE (int)Month AS Month, ArrDelay, DepDelay;
b1_grp = GROUP b1_rec BY Month;
b1_tot = FOREACH b1_grp {
  arr_pos = FILTER b1_rec BY ArrDelay > 0;
  dep_pos = FILTER b1_rec BY DepDelay > 0;
  GENERATE group AS Month, SUM(arr_pos.ArrDelay) AS ArrDelay, SUM(dep_pos.DepDelay) AS DepDelay;
};
b1_sorted = ORDER b1_tot BY Month ASC;
rmf /user/hadoopuser/bai1_month_delay;
STORE b1_sorted INTO '/user/hadoopuser/bai1_month_delay' USING PigStorage(',');

-- Bai 2: Thang co tong thoi gian tre lon nhat (dung valid)
b2_rec = FOREACH valid GENERATE (int)Month AS Month, ArrDelay, DepDelay;
b2_grp = GROUP b2_rec BY Month;
b2_tot = FOREACH b2_grp {
  arr_pos = FILTER b2_rec BY ArrDelay > 0;
  dep_pos = FILTER b2_rec BY DepDelay > 0;
  GENERATE group AS Month, SUM(arr_pos.ArrDelay) AS SumArr, SUM(dep_pos.DepDelay) AS SumDep;
};
b2_arr = ORDER b2_tot BY SumArr DESC;
b2_dep = ORDER b2_tot BY SumDep DESC;
rmf /user/hadoopuser/bai2_max_arr;
rmf /user/hadoopuser/bai2_max_dep;
STORE b2_arr INTO '/user/hadoopuser/bai2_max_arr' USING PigStorage(',');
STORE b2_dep INTO '/user/hadoopuser/bai2_max_dep' USING PigStorage(',');

-- Bai 3: 5 hang bay co ArrDelay trung binh thap nhat
b3_raw = FOREACH valid GENERATE UniqueCarrier AS Carrier, ArrDelay;
b3_grp = GROUP b3_raw BY Carrier;
b3_avg = FOREACH b3_grp GENERATE group AS Carrier,
  ROUND_TO(AVG(b3_raw.ArrDelay), 2) AS AvgArr, COUNT_STAR(b3_raw) AS NFlights;
b3_sorted = ORDER b3_avg BY AvgArr ASC;
b3_best5 = LIMIT b3_sorted 5;
rmf /user/hadoopuser/bai3_best5_carrier;
STORE b3_best5 INTO '/user/hadoopuser/bai3_best5_carrier' USING PigStorage(',');

-- Bai 4: 10 san bay xuat phat co tong ArrDelay duong cao nhat
b4_late = FILTER dataset BY ArrDelay IS NOT NULL AND ArrDelay > 0
  AND Origin IS NOT NULL AND Origin != '';
b4_grp = GROUP b4_late BY Origin;
b4_tot = FOREACH b4_grp GENERATE group AS Origin, SUM(b4_late.ArrDelay) AS TotArrDelay,
  COUNT_STAR(b4_late) AS NLate;
b4_sorted = ORDER b4_tot BY TotArrDelay DESC;
b4_top10 = LIMIT b4_sorted 10;
rmf /user/hadoopuser/bai4_top10_origin;
STORE b4_top10 INTO '/user/hadoopuser/bai4_top10_origin' USING PigStorage(',');

-- Bai 5: Ty le chuyen bay bi tre theo thang (loai Cancelled == '1')
b5_fl = FILTER dataset BY Cancelled != '1';
b5_raw = FOREACH b5_fl GENERATE (int)Month AS M,
  (((ArrDelay IS NOT NULL AND ArrDelay > 0) OR
    (DepDelay IS NOT NULL AND DepDelay > 0)) ? 1 : 0) AS IsDelay;
b5_grp = GROUP b5_raw BY M;
b5_rate = FOREACH b5_grp GENERATE group AS Month, COUNT_STAR(b5_raw) AS NFlights,
  ROUND_TO(100.0 * SUM(b5_raw.IsDelay) / COUNT_STAR(b5_raw), 2) AS DelayPct;
b5_sorted = ORDER b5_rate BY Month ASC;
rmf /user/hadoopuser/bai5_month_delay_rate;
STORE b5_sorted INTO '/user/hadoopuser/bai5_month_delay_rate' USING PigStorage(',');

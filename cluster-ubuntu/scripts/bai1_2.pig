-- Bai 1 & Bai 2 (1987-1996)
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

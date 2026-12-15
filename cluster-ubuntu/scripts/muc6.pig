-- Muc 6.2, 6.3, 6.4, 6.6
SET default_parallel 4;
dataset_raw = LOAD '/dataexpo/{1987,1988,1989,1990,1991,1992,1993,1994,1995,1996}.csv'
  USING PigStorage(',') AS (
    Year:chararray, Month:chararray, DayofMonth:chararray, DayOfWeek:chararray,
    DepTime:chararray, CRSDepTime:chararray, ArrTime:chararray, CRSArrTime:chararray,
    UniqueCarrier:chararray, FlightNum:chararray, TailNum:chararray,
    ActualElapsedTime:chararray, CRSElapsedTime:chararray, AirTime:chararray,
    ArrDelay:int, DepDelay:int, Origin:chararray
  );
dataset = FILTER dataset_raw BY Year != 'Year';
valid = FILTER dataset BY (ArrDelay IS NOT NULL) AND (DepDelay IS NOT NULL);

m62_g = GROUP dataset ALL;
m62_c = FOREACH m62_g GENERATE COUNT_STAR(dataset) AS all_rows, COUNT(dataset.ArrDelay) AS has_arrdelay;
rmf /user/hadoopuser/muc6_2_count;
STORE m62_c INTO '/user/hadoopuser/muc6_2_count' USING PigStorage(',');

g_car = GROUP dataset BY UniqueCarrier;
m63_o = FOREACH g_car { o = DISTINCT dataset.Origin; GENERATE group AS Carrier, COUNT(o) AS NOrigins; };
m63_s = ORDER m63_o BY NOrigins DESC;
rmf /user/hadoopuser/muc6_3_distinct;
STORE m63_s INTO '/user/hadoopuser/muc6_3_distinct' USING PigStorage(',');

m64_per = FOREACH g_car GENERATE group AS Carrier, COUNT_STAR(dataset) AS N;
m64_gt = GROUP m64_per ALL;
m64_tot = FOREACH m64_gt GENERATE SUM(m64_per.N) AS Total;
m64_x = CROSS m64_per, m64_tot;
m64_sh = FOREACH m64_x GENERATE m64_per::Carrier AS Carrier, m64_per::N AS N,
  ROUND_TO(100.0 * m64_per::N / m64_tot::Total, 2) AS Pct;
m64_s = ORDER m64_sh BY N DESC;
rmf /user/hadoopuser/muc6_4_share;
STORE m64_s INTO '/user/hadoopuser/muc6_4_share' USING PigStorage(',');

m66_g1 = GROUP valid BY Origin;
m66_cnt = FOREACH m66_g1 GENERATE group AS Origin, COUNT_STAR(valid) AS N;
m66_l15 = FILTER valid BY ArrDelay > 15;
m66_g2 = GROUP m66_l15 BY Origin;
m66_late = FOREACH m66_g2 GENERATE group AS Origin, COUNT_STAR(m66_l15) AS NLate;
m66_j = JOIN m66_cnt BY Origin, m66_late BY Origin;
m66_r = FOREACH m66_j GENERATE m66_cnt::Origin AS Origin, m66_cnt::N AS N, m66_late::NLate AS NLate,
  ROUND_TO(100.0 * m66_late::NLate / m66_cnt::N, 2) AS PctLate15;
m66_s = ORDER m66_r BY N DESC;
m66_top = LIMIT m66_s 10;
rmf /user/hadoopuser/muc6_6_join;
STORE m66_top INTO '/user/hadoopuser/muc6_6_join' USING PigStorage(',');

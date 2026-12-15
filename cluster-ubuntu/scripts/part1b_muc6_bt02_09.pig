-- Part 1B: Multi-Query Pig batch cho Muc 6.2-6.6 va BT02-BT09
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

-- Muc 6.2: COUNT_STAR vs COUNT
m62_g = GROUP dataset ALL;
m62_c = FOREACH m62_g GENERATE COUNT_STAR(dataset) AS all_rows, COUNT(dataset.ArrDelay) AS has_arrdelay;
rmf /user/hadoopuser/muc6_2_count;
STORE m62_c INTO '/user/hadoopuser/muc6_2_count' USING PigStorage(',');

-- Muc 6.3 & 6.4: DISTINCT Origin & CROSS share %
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

-- Muc 6.6: JOIN Origin total vs ArrDelay > 15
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

-- BT02: So chuyen bay theo nam (q_year_count)
bt02_g = GROUP dataset BY Year;
bt02_c = FOREACH bt02_g GENERATE group AS Year, COUNT_STAR(dataset) AS NFlights;
bt02_s = ORDER bt02_c BY Year ASC;
rmf /user/hadoopuser/q_year_count;
STORE bt02_s INTO '/user/hadoopuser/q_year_count' USING PigStorage(',');

-- BT03: So chuyen bi huy theo thang
bt03_f = FILTER dataset BY Cancelled == '1';
bt03_m = FOREACH bt03_f GENERATE (int)Month AS Month;
bt03_g = GROUP bt03_m BY Month;
bt03_c = FOREACH bt03_g GENERATE group AS Month, COUNT_STAR(bt03_m) AS NCancelled;
bt03_s = ORDER bt03_c BY Month ASC;
rmf /user/hadoopuser/bt03_cancel_month;
STORE bt03_s INTO '/user/hadoopuser/bt03_cancel_month' USING PigStorage(',');

-- BT04: 10 hang co nhieu chuyen nhat (cung phuc vu BT10)
bt04_s = ORDER m64_per BY N DESC;
bt04_top10 = LIMIT bt04_s 10;
rmf /user/hadoopuser/bt04_top10_carrier;
STORE bt04_top10 INTO '/user/hadoopuser/bt04_top10_carrier' USING PigStorage(',');

-- BT05: 10 tuyen bay (Origin, Dest) nhieu chuyen nhat
bt05_g = GROUP dataset BY (Origin, Dest);
bt05_c = FOREACH bt05_g GENERATE FLATTEN(group) AS (Origin, Dest), COUNT_STAR(dataset) AS NFlights;
bt05_s = ORDER bt05_c BY NFlights DESC;
bt05_top10 = LIMIT bt05_s 10;
rmf /user/hadoopuser/bt05_top10_route;
STORE bt05_top10 INTO '/user/hadoopuser/bt05_top10_route' USING PigStorage(',');

-- BT06: ArrDelay trung binh theo ngay trong tuan (DayOfWeek)
bt06_f = FILTER dataset BY ArrDelay IS NOT NULL;
bt06_r = FOREACH bt06_f GENERATE (int)DayOfWeek AS DayOfWeek, ArrDelay;
bt06_g = GROUP bt06_r BY DayOfWeek;
bt06_a = FOREACH bt06_g GENERATE group AS DayOfWeek,
  ROUND_TO(AVG(bt06_r.ArrDelay), 2) AS AvgArrDelay, COUNT_STAR(bt06_r) AS NFlights;
bt06_s = ORDER bt06_a BY DayOfWeek ASC;
rmf /user/hadoopuser/bt06_dow_delay;
STORE bt06_s INTO '/user/hadoopuser/bt06_dow_delay' USING PigStorage(',');

-- BT07: Tong quang duong bay theo hang (Top 5)
bt07_r = FOREACH dataset GENERATE UniqueCarrier AS Carrier, (int)Distance AS Dist;
bt07_f = FILTER bt07_r BY Dist IS NOT NULL AND Dist > 0;
bt07_g = GROUP bt07_f BY Carrier;
bt07_t = FOREACH bt07_g GENERATE group AS Carrier, SUM(bt07_f.Dist) AS TotalDist, COUNT_STAR(bt07_f) AS NFlights;
bt07_s = ORDER bt07_t BY TotalDist DESC;
bt07_top5 = LIMIT bt07_s 5;
rmf /user/hadoopuser/bt07_top5_distance;
STORE bt07_top5 INTO '/user/hadoopuser/bt07_top5_distance' USING PigStorage(',');

-- BT08: So chuyen chuyen huong (Diverted == '1') theo nam
bt08_f = FILTER dataset BY Diverted == '1';
bt08_g = GROUP bt08_f BY Year;
bt08_c = FOREACH bt08_g GENERATE group AS Year, COUNT_STAR(bt08_f) AS NDiverted;
bt08_s = ORDER bt08_c BY Year ASC;
rmf /user/hadoopuser/bt08_diverted_year;
STORE bt08_s INTO '/user/hadoopuser/bt08_diverted_year' USING PigStorage(',');

-- BT09: 5 chuyen bay co ArrDelay lon nhat
bt09_f = FILTER dataset BY ArrDelay IS NOT NULL;
bt09_p = FOREACH bt09_f GENERATE Year, Month, DayofMonth, UniqueCarrier, Origin, Dest, ArrDelay;
bt09_s = ORDER bt09_p BY ArrDelay DESC;
bt09_top5 = LIMIT bt09_s 5;
rmf /user/hadoopuser/bt09_top5_late_flights;
STORE bt09_top5 INTO '/user/hadoopuser/bt09_top5_late_flights' USING PigStorage(',');

-- Part 2A: Multi-Query Pig batch cho BT11, BT12 (87-96), BT13 (JOIN & COGROUP), BT14 (Level)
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

-- BT11: Ty le huy chuyen theo hang (>= 10,000 chuyen)
bt11_g = GROUP dataset BY UniqueCarrier;
bt11_r = FOREACH bt11_g {
  canc = FILTER dataset BY Cancelled == '1';
  GENERATE group AS Carrier, COUNT_STAR(dataset) AS TotalFlights, COUNT_STAR(canc) AS CancelledFlights;
};
bt11_f = FILTER bt11_r BY TotalFlights >= 10000;
bt11_p = FOREACH bt11_f GENERATE Carrier, TotalFlights, CancelledFlights,
  ROUND_TO(100.0 * CancelledFlights / TotalFlights, 2) AS CancelPct;
bt11_s = ORDER bt11_p BY CancelPct DESC;
rmf /user/hadoopuser/bt11_cancel_rate_carrier;
STORE bt11_s INTO '/user/hadoopuser/bt11_cancel_rate_carrier' USING PigStorage(',');

-- BT12 (Phan 1): Kiem tra CancellationCode khac rong/NA tren 1987-1996
bt12_r = FOREACH dataset GENERATE Year,
  (Cancelled == '1' ? 1 : 0) AS IsCanc,
  ((CancellationCode IS NOT NULL AND CancellationCode != '' AND CancellationCode != 'NA') ? 1 : 0) AS HasCode;
bt12_g = GROUP bt12_r BY Year;
bt12_c = FOREACH bt12_g GENERATE group AS Year, COUNT_STAR(bt12_r) AS TotalFlights,
  SUM(bt12_r.IsCanc) AS CancelledFlights, SUM(bt12_r.HasCode) AS HasCancelCode;
bt12_s = ORDER bt12_c BY Year ASC;
rmf /user/hadoopuser/bt12_check_87_96;
STORE bt12_s INTO '/user/hadoopuser/bt12_check_87_96' USING PigStorage(',');

-- BT13: JOIN & COGROUP ket qua Bai 3 voi carriers.csv
carriers_raw = LOAD '/dataexpo/carriers.csv' USING PigStorage(',') AS (Code:chararray, Description:chararray);
carriers = FILTER carriers_raw BY Code != 'Code';

b3_raw = FOREACH valid GENERATE UniqueCarrier AS Carrier, ArrDelay;
b3_grp = GROUP b3_raw BY Carrier;
b3_avg = FOREACH b3_grp GENERATE group AS Carrier,
  ROUND_TO(AVG(b3_raw.ArrDelay), 2) AS AvgArr, COUNT_STAR(b3_raw) AS NFlights;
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

-- BT14: Phan loai muc do tre theo hang (DungGio <= 0, TreNhe 1..15, TreNang > 15)
bt14_f = FILTER dataset BY ArrDelay IS NOT NULL;
bt14_lv = FOREACH bt14_f GENERATE UniqueCarrier AS Carrier,
  (ArrDelay <= 0 ? 'DungGio' : (ArrDelay <= 15 ? 'TreNhe' : 'TreNang')) AS Level,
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

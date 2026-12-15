-- BT12 (Phan 2): Phan tich CancellationCode tren 2004 & 2008 (cac nam co du lieu)
SET default_parallel 4;

extra_raw = LOAD '/dataexpo_extra/{2004,2008}.csv'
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
extra = FILTER extra_raw BY Year != 'Year';

chk = FOREACH extra GENERATE Year,
  (Cancelled == '1' ? 1 : 0) AS IsCanc,
  ((CancellationCode IS NOT NULL AND CancellationCode != '' AND CancellationCode != 'NA') ? 1 : 0) AS HasCode;
chk_g = GROUP chk BY Year;
chk_c = FOREACH chk_g GENERATE group AS Year, COUNT_STAR(chk) AS TotalFlights,
  SUM(chk.IsCanc) AS CancelledFlights, SUM(chk.HasCode) AS HasCancelCode;
chk_s = ORDER chk_c BY Year ASC;
rmf /user/hadoopuser/bt12_check_extra;
STORE chk_s INTO '/user/hadoopuser/bt12_check_extra' USING PigStorage(',');

has_code = FILTER extra BY CancellationCode MATCHES '[ABCD]';
g_yc = GROUP has_code BY (Year, CancellationCode);
c_yc = FOREACH g_yc GENERATE FLATTEN(group) AS (Year, Code), COUNT_STAR(has_code) AS Cnt;
g_y = GROUP c_yc BY Year;
tot_y = FOREACH g_y GENERATE group AS Year, SUM(c_yc.Cnt) AS YTotal;
j = JOIN c_yc BY Year, tot_y BY Year;
dist = FOREACH j GENERATE c_yc::Year AS Year, c_yc::Code AS Code, c_yc::Cnt AS Count,
  ROUND_TO(100.0 * c_yc::Cnt / tot_y::YTotal, 2) AS Pct;
dist_s = ORDER dist BY Year ASC, Code ASC;
rmf /user/hadoopuser/bt12_dist_extra;
STORE dist_s INTO '/user/hadoopuser/bt12_dist_extra' USING PigStorage(',');

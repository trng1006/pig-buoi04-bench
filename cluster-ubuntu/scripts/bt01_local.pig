-- BT01: Xem luoc do va 10 ban ghi dau tien tren 1987.csv (che do local)
dataset_raw = LOAD '/home/hadoopuser/Desktop/1987.csv'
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
DESCRIBE dataset_raw;
top10_raw = LIMIT dataset_raw 10;
DUMP top10_raw;
dataset = FILTER dataset_raw BY Year != 'Year';
top5_clean = LIMIT dataset 5;
DUMP top5_clean;

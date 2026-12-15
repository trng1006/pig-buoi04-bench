-- BT10: EXPLAIN ke hoach MapReduce cho BT04
dataset_raw = LOAD '/dataexpo/{1987,1988,1989,1990,1991,1992,1993,1994,1995,1996}.csv'
  USING PigStorage(',') AS (
    Year:chararray, Month:chararray, DayofMonth:chararray, DayOfWeek:chararray,
    DepTime:chararray, CRSDepTime:chararray, ArrTime:chararray, CRSArrTime:chararray,
    UniqueCarrier:chararray
  );
dataset = FILTER dataset_raw BY Year != 'Year';
g = GROUP dataset BY UniqueCarrier;
cnt = FOREACH g GENERATE group AS Carrier, COUNT_STAR(dataset) AS NFlights;
s = ORDER cnt BY NFlights DESC;
top10 = LIMIT s 10;
EXPLAIN top10;

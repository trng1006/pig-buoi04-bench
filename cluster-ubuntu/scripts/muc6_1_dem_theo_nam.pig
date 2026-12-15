-- Muc 6.1: Dem so chuyen bay cua mot nam (tham so YEAR)
data = LOAD '/dataexpo/$YEAR.csv' USING PigStorage(',');
rows = FILTER data BY $0 != 'Year';
g = GROUP rows ALL;
n = FOREACH g GENERATE '$YEAR' AS year, COUNT_STAR(rows) AS n_flights;
DUMP n;

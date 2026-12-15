# BT25: Viet lai Bai 3 (5 hang co ArrDelay TB thap nhat, 1987-1996) bang PySpark DataFrame
import time
from pyspark.sql import SparkSession
from pyspark.sql import functions as F

t0 = time.time()
spark = (
    SparkSession.builder
    .appName("Buoi04-BT25-PySpark-Bai3")
    .master("local[*]")
    .getOrCreate()
)
spark.sparkContext.setLogLevel("ERROR")

paths = [f"hdfs://hadoop-master:9000/dataexpo/{y}.csv" for y in range(1987, 1997)]
df = (
    spark.read.option("header", True)
    .option("nullValue", "NA")
    .csv(paths)
    .select(
        F.col("UniqueCarrier").alias("Carrier"),
        F.col("ArrDelay").cast("int").alias("ArrDelay"),
        F.col("DepDelay").cast("int").alias("DepDelay"),
    )
    .filter(F.col("ArrDelay").isNotNull() & F.col("DepDelay").isNotNull())
)

best5 = (
    df.groupBy("Carrier")
    .agg(
        F.round(F.avg("ArrDelay"), 2).alias("AvgArr"),
        F.count("*").alias("NFlights"),
    )
    .orderBy(F.col("AvgArr").asc())
    .limit(5)
    .collect()
)

elapsed = time.time() - t0
print("Carrier,AvgArr,NFlights")
for r in best5:
    print(f"{r['Carrier']},{r['AvgArr']:.2f},{r['NFlights']}")
print(f"PYSPARK_ELAPSED_SEC={elapsed:.2f}")
spark.stop()

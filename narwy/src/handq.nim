## The same query written for nanuq alone, in a file that does not see narwy.
import nanuq
proc make*(g: seq[string], x: seq[float]): DataFrame = newDataFrame(@[series("g", g), series("x", x)])
proc byHand*(q: DataFrame): DataFrame =
  q.filter(col("x") > 10.0).groupBy("g").agg(col("x").mean.alias("mean"), col("x").max.alias("max")).sort("g")
proc lazily*(q: DataFrame): DataFrame =
  q.lazy.filter(col("x") > 10.0).groupBy("g").agg(col("x").mean.alias("mean"), col("x").max.alias("max")).sort("g").collect

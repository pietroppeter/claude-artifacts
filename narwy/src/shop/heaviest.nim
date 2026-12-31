import narwy

proc heaviest*[T](df: T; group, weight: string): T =
  mixin fromNative, toNative
  fromNative(df)
    .groupBy(group)
    .agg(col(weight).max)
    .sort(group)
    .toNative(T)

## The same four operations, importing Arraymancer as source.
import arraymancer
let a = [[1.0, 2.0], [3.0, 4.0]].toTensor
let b = [[0.5, 0.0], [0.0, 2.0]].toTensor
echo (a * b).toFlatSeq
echo exp([0.0, 1.0].toTensor).toFlatSeq
echo a.sum
let (_, s, _) = svd(a)
echo s.toFlatSeq

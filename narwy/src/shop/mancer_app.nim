import datamancer
import narwy/datamancer as bridge
import heaviest

let whales = toDf({"sea": ["Kara", "Baffin", "Kara"],
                   "tons": [1.4, 0.9, 1.6]})
echo whales.heaviest("sea", "tons")

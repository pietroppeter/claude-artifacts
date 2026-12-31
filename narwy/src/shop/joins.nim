import datamancer

let whales = toDf({"bay": ["Disko", "Disko", "Baffin"],
                   "whale": ["Tusk", "Swirl", "Solo"]})
let boats = toDf({"bay": ["Disko", "Disko", "Nuuk"],
                  "boat": ["Anna", "Bo", "Carl"]})
echo innerJoin(whales, boats, by = "bay")

let effective ~contract ~year =
  Printf.sprintf
    "%s.startSeasonYear <= %s AND (%s.endSeasonYear IS NULL OR \
     %s.endSeasonYear >= %s)"
    contract year contract contract year

let active ~year ~start_year ~end_year =
  start_year <= year
  && Option.fold ~none:true ~some:(fun last -> year <= last) end_year

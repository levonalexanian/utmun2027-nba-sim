let opening_year = 2026
let teams = Domain.team_count
let rounds = 2
let picks = teams * rounds
let lottery_slots = 16
let weighted_slots = 4
let round_for_pick number = ((number - 1) / teams) + 1
let pick_number ~round ~position = ((round - 1) * teams) + position

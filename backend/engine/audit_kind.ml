type t =
  | Trade_approved
  | Trade_pending
  | Trade_rejected
  | Trade_reverted
  | Free_agent_signed
  | Free_agent_listed
  | Free_agent_bid
  | Free_agent_closed
  | Player_released
  | Draft_selection
  | Draft_pick_resolved
  | Draft_pick_passed
  | Draft_reset
  | Expansion_selection
  | Roster_edit
  | Contract_edit
  | Tactics_edit
  | Staff_edit
  | Settings_edit
  | Phase_change
  | Postseason_reveal
  | Snapshot_created
  | Sim_run
  | Injury_edit
  | Popularity_edit
  | Draft_lottery
  | Rollback

let to_string = function
  | Trade_approved -> "TRADE_APPROVED"
  | Trade_pending -> "TRADE_PENDING"
  | Trade_rejected -> "TRADE_REJECTED"
  | Trade_reverted -> "TRADE_REVERTED"
  | Free_agent_signed -> "FREE_AGENT_SIGNED"
  | Free_agent_listed -> "FREE_AGENT_LISTED"
  | Free_agent_bid -> "FREE_AGENT_BID"
  | Free_agent_closed -> "FREE_AGENT_CLOSED"
  | Player_released -> "PLAYER_RELEASED"
  | Draft_selection -> "DRAFT_SELECTION"
  | Draft_pick_resolved -> "DRAFT_PICK_RESOLVED"
  | Draft_pick_passed -> "DRAFT_PICK_PASSED"
  | Draft_reset -> "DRAFT_RESET"
  | Expansion_selection -> "EXPANSION_SELECTION"
  | Roster_edit -> "ROSTER_EDIT"
  | Contract_edit -> "CONTRACT_EDIT"
  | Tactics_edit -> "TACTICS_EDIT"
  | Staff_edit -> "STAFF_EDIT"
  | Settings_edit -> "SETTINGS_EDIT"
  | Phase_change -> "PHASE_CHANGE"
  | Postseason_reveal -> "POSTSEASON_REVEAL"
  | Snapshot_created -> "SNAPSHOT_CREATED"
  | Sim_run -> "SIM_RUN"
  | Injury_edit -> "INJURY_EDIT"
  | Popularity_edit -> "POPULARITY_EDIT"
  | Draft_lottery -> "DRAFT_LOTTERY"
  | Rollback -> "ROLLBACK"

let all =
  [
    Trade_approved;
    Trade_pending;
    Trade_rejected;
    Trade_reverted;
    Free_agent_signed;
    Free_agent_listed;
    Free_agent_bid;
    Free_agent_closed;
    Player_released;
    Draft_selection;
    Draft_pick_resolved;
    Draft_pick_passed;
    Draft_reset;
    Expansion_selection;
    Roster_edit;
    Contract_edit;
    Tactics_edit;
    Staff_edit;
    Settings_edit;
    Phase_change;
    Postseason_reveal;
    Snapshot_created;
    Sim_run;
    Injury_edit;
    Popularity_edit;
    Draft_lottery;
    Rollback;
  ]

let of_string = Domain.decode (List.map (fun k -> (k, to_string k)) all)

let checkpoints =
  [
    Snapshot_created;
    Sim_run;
    Phase_change;
    Settings_edit;
    Draft_reset;
    Rollback;
  ]

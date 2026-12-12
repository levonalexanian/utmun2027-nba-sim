open Db

type scope = Listing of int | Season of int

let pending = function
  | Listing id -> ("b.status='PENDING' AND b.freeAgentId=?", [ int id ])
  | Season id ->
      ( "b.status='PENDING' AND EXISTS (SELECT 1 FROM FreeAgent f WHERE \
         f.id=b.freeAgentId AND f.seasonId=?)",
        [ int id ] )

let count db scope =
  let where, args = pending scope in
  scalar_int db
    ("SELECT COUNT(*) AS value FROM FreeAgentBid b JOIN FreeAgent current ON \
      current.id=b.freeAgentId AND current.bidRound=b.bidRound AND \
      current.status='AVAILABLE' WHERE " ^ where)
    args

let withdraw db scope =
  let where, args = pending scope in
  exec db
    ("UPDATE FreeAgentBid AS b SET status='WITHDRAWN',decidedAt=" ^ now
   ^ " WHERE " ^ where)
    args

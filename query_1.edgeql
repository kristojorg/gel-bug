with
  data := (
    select Result {
      riderId,
      time,
      stageNumber,
      allTimes:= (
        with
          allRiderResults:= (
            select detached Result
            filter .stageNumber <= Result.stageNumber
              and .riderId = Result.riderId
          ),
          durations:= allRiderResults.time
        select durations
      ),
      cumulativeTime:= (
        with 
          allRiderResults:= (
            select detached Result
            filter .stageNumber <= Result.stageNumber
              and .riderId = Result.riderId
          ),
          durations:= allRiderResults.time
        select to_duration(seconds:= sum(duration_get(durations, "totalseconds")))
      ),
    }
    filter .stageNumber = 2
    order by .cumulativeTime
  ),
  leaderTime := min(data.cumulativeTime),
  enumerated := enumerate(data),
for item in enumerated
union (
  select {
    riderId:= item.1.riderId,
    allTimes:= item.1.allTimes,
    cumulativeTime := item.1.cumulativeTime,
    leaderTime := leaderTime,
    diff := item.1.cumulativeTime - leaderTime,
    position := <int16>item.0 + 1
  }
);
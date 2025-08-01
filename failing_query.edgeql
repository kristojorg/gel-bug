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
      allTimes2:= (
        select detached Result
        filter 
          .stageNumber <= Result.stageNumber
          and .riderId = Result.riderId
      ).time,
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
      cumulativeTime2:= (
        with
          allRiderTimes:= (
            select detached Result
            filter .stageNumber <= Result.stageNumber
              and .riderId = Result.riderId
          ).time
        select  to_duration(seconds:= sum(duration_get(allRiderTimes, "totalseconds")))
      )
    }
    filter .stageNumber = 2
    order by .cumulativeTime
  ),
  leaderTime := min(data.cumulativeTime),
  leaderTime2:= min(data.cumulativeTime2),
  enumerated := enumerate(data),
for item in enumerated
union (
  select {
    riderId:= item.1.riderId,
    allTimes:= item.1.allTimes,
    allTimes2:= item.1.allTimes2,
    cumulativeTime := item.1.cumulativeTime,
    cumulativeTime2 := item.1.cumulativeTime2,
    leaderTime := leaderTime,
    leaderTime2 := leaderTime2,
    diff := item.1.cumulativeTime - leaderTime,
    diff2:= item.1.cumulativeTime2 - leaderTime2,
    position := <int16>item.0 + 1
  }
);
# Steps to reproduce

1. `pnpm install`
2. `gel project init`
3. `bun seed.ts` to seed the db with 4 basic results
4. `gel ui` to open the ui editor.

The basic setup is this. You have 4 results for 2 different riders and 2 different stages of a race. Rider 1 completed both stages in 1 hour and Rider 2 completed both stages in 2 hours (each). So rider 1 should have a cumulative time of 2 hours and rider 2 should have a cumulative time of 4 hours.

Here's the catch. In our query, we want to calculate the difference between the cumulative time of the rider and the cumulative time of the leader, to show how far behind the rider is from the leader. I have two queries I built that do this in slightly different ways. Each of these queries fails in a different context.

## Query 1

This version of the query calculates cumulative times by selecting detached results with a filter, then assigning the durations to a variable, then summing those durations.

**Note:** The query includes some extra fields, like we are selecting allTimes for debugging purposes. Initially focus on the `diff` and `leaderTime` fields.

```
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
```

### Results

#### Gel CLI: **SUCCESS**

```
❯ gel query 'with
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
);'
{
  "riderId": 1,
  "allTimes": ["PT1H", "PT1H"],
  "cumulativeTime": "PT2H",
  "leaderTime": "PT2H",
  "diff": "PT0S",
  "position": 1
}
{
  "riderId": 2,
  "allTimes": ["PT2H", "PT2H"],
  "cumulativeTime": "PT4H",
  "leaderTime": "PT2H",
  "diff": "PT2H",
  "position": 2
}
```

Rider 2 shows a diff of 2 hours after stage 2, which is correct.

### Gel REPL: **FAIL**

```
gel_bug:main> with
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
{
  Object {
    riderId: 1,
    allTimes: {<duration>'1:00:00', <duration>'1:00:00'},
    cumulativeTime: <duration>'2:00:00',
    leaderTime: <duration>'2:00:00',
    diff: <duration>'0:00:00',
    position: 1,
  },
  Object {
    riderId: 2,
    allTimes: {<duration>'2:00:00', <duration>'2:00:00'},
    cumulativeTime: <duration>'4:00:00',
    leaderTime: <duration>'4:00:00',
    diff: <duration>'0:00:00',
    position: 2,
  },
}
```

Rider 2 shows a diff of 0 hours, which is incorrect. The cumulative time is the same, the `allTimes` value is the same, but the leader time is different somehow.

### Gel UI: **FAIL**

Same result as the REPL.

## Query 2

This version of the query is slightly different. It selects the times without assigning them to a variable. This version seems to work in all contexts.

```
with
  data := (
    select Result {
      riderId,
      time,
      stageNumber,
      allTimes2:= (
        select detached Result
        filter
          .stageNumber <= Result.stageNumber
          and .riderId = Result.riderId
      ).time,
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
    order by .cumulativeTime2
  ),
  leaderTime2:= min(data.cumulativeTime2),
  enumerated := enumerate(data),
for item in enumerated
union (
  select {
    riderId:= item.1.riderId,
    allTimes2:= item.1.allTimes2,
    cumulativeTime2 := item.1.cumulativeTime2,
    leaderTime2 := leaderTime2,
    diff2:= item.1.cumulativeTime2 - leaderTime2,
    position := <int16>item.0 + 1
  }
);
```

### Results

Appears to work in all contexts. Here it is in the repl:

```
gel_bug:main> with
  data := (
    select Result {
      riderId,
      time,
      stageNumber,
      allTimes2:= (
        select detached Result
        filter
          .stageNumber <= Result.stageNumber
          and .riderId = Result.riderId
      ).time,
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
    order by .cumulativeTime2
  ),
  leaderTime2:= min(data.cumulativeTime2),
  enumerated := enumerate(data),
for item in enumerated
union (
  select {
    riderId:= item.1.riderId,
    allTimes2:= item.1.allTimes2,
    cumulativeTime2 := item.1.cumulativeTime2,
    leaderTime2 := leaderTime2,
    diff2:= item.1.cumulativeTime2 - leaderTime2,
    position := <int16>item.0 + 1
  }
);
{
  Object {
    riderId: 1,
    allTimes2: {<duration>'1:00:00', <duration>'1:00:00'},
    cumulativeTime2: <duration>'2:00:00',
    leaderTime2: <duration>'2:00:00',
    diff2: <duration>'0:00:00',
    position: 1,
  },
  Object {
    riderId: 2,
    allTimes2: {<duration>'2:00:00', <duration>'2:00:00'},
    cumulativeTime2: <duration>'4:00:00',
    leaderTime2: <duration>'2:00:00',
    diff2: <duration>'2:00:00',
    position: 2,
  },
}
```

I don't understand how this version is any different from the first version. To me, the result should be the same (as it is in when running the first version in the CLI). I would say there is a bug in the repl/ui execution for the first version of the query.

## Query 3

A combined query, including both of the techniques we tried above.

Results:

Query style 1 works only in the CLI. It does not work in the REPL or UI. Query style 2 works in all contexts.

- REPL:
  - diff: "PT0H" **FAIL**
  - diff2: "PT2h" **PASS**
- CLI:
  - diff: "PT2H" **PASS**
  - diff2: "PT2h" **PASS**
- UI:
  - diff: "PT0H" **FAIL**
  - diff2: "PT2h" **PASS**

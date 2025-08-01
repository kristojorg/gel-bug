import { createClient } from "gel";
import e from "./dbschema/edgeql-js";

const client = createClient(); // get connection details automatically

// Query always returns an array of result, even for single object queries
const restult1 = await client.query(`
insert Result {
  riderId:= 1,
  stageNumber:= 1,
  time:= <duration>'PT1H'
};
`);
const restult2 = await client.query(`
  insert Result {
    riderId:= 1,
    stageNumber:= 2,
    time:= <duration>'PT1H'
  };
  `);

const result3 = await client.query(`
  insert Result {
    riderId:= 2,
    stageNumber:= 1,
    time:= <duration>'PT2H'
  };
`);

const result4 = await client.query(`
  insert Result {
    riderId:= 2,
    stageNumber:= 2,
    time:= <duration>'PT2H'
  };
`);

CREATE MIGRATION m1zwt36duzbx5dd4mot45ugs3l7zgc5mdoeygibdqrere7obkemlna
    ONTO initial
{
  CREATE FUTURE simple_scoping;
  CREATE TYPE default::Result {
      CREATE PROPERTY riderId: std::int16;
      CREATE PROPERTY stageNumber: std::int16;
      CREATE PROPERTY time: std::duration;
  };
};

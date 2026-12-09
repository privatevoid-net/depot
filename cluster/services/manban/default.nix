{ config, ... }:

{
  ways = config.lib.forService "manban" {
    projects = {
      target = "http://10.2.100.1:30002";
      domainSuffix = "manic.systems";
    };
  };
}
